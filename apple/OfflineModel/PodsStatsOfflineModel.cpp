#include "PodsStatsOfflineModel.h"
#include "llama.h"

#include <algorithm>
#include <atomic>
#include <cstring>
#include <memory>
#include <mutex>
#include <new>
#include <string>
#include <vector>

struct PodsStatsModelJob {
    std::atomic_bool cancelled{false};
};

PodsStatsModelJob *pods_stats_model_job_create(void) {
    return new (std::nothrow) PodsStatsModelJob;
}

void pods_stats_model_job_cancel(PodsStatsModelJob *job) {
    job->cancelled.store(true);
}

void pods_stats_model_job_free(PodsStatsModelJob *job) {
    delete job;
}

static bool cancelled(void *job) {
    return static_cast<PodsStatsModelJob *>(job)->cancelled.load();
}

int32_t pods_stats_model_generate(PodsStatsModelJob *job, const char *model_path, const char *prompt,
                                 char *output, int32_t output_capacity) {
    constexpr int32_t context_length = 2048;
    constexpr int32_t response_tokens = 240;
    constexpr int32_t max_prompt_tokens = context_length - response_tokens;
    const size_t prompt_size = std::strlen(prompt);
    if (cancelled(job) || prompt_size == 0 || prompt_size > 16384 || output_capacity < 2) {
        return -1;
    }

    try {
        static std::once_flag backend;
        std::call_once(backend, [] {
            llama_log_set([](enum ggml_log_level, const char *, void *) {}, nullptr);
            llama_backend_init();
        });

        auto model_params = llama_model_default_params();
        model_params.n_gpu_layers = 0;
        model_params.progress_callback_user_data = job;
        model_params.progress_callback = [](float, void *data) { return !cancelled(data); };
        std::unique_ptr<llama_model, decltype(&llama_model_free)> model(
            llama_model_load_from_file(model_path, model_params), llama_model_free);
        if (!model || cancelled(job)) {
            return -1;
        }

        auto context_params = llama_context_default_params();
        context_params.n_ctx = context_length;
        context_params.n_batch = context_length;
        context_params.n_threads = 4;
        context_params.n_threads_batch = 4;
        context_params.abort_callback = cancelled;
        context_params.abort_callback_data = job;
        std::unique_ptr<llama_context, decltype(&llama_free)> context(
            llama_init_from_model(model.get(), context_params), llama_free);
        if (!context) {
            return -1;
        }

        const llama_vocab *vocab = llama_model_get_vocab(model.get());
        std::vector<llama_token> tokens(max_prompt_tokens);
        // Qwen ChatML 的控制标记必须作为特殊 token 解析；超长输入时按首尾保留策略截断，防止多轮对话失败。
        int32_t prompt_tokens = llama_tokenize(vocab, prompt, static_cast<int32_t>(prompt_size),
            tokens.data(), static_cast<int32_t>(tokens.size()), false, true);
        if (prompt_tokens < 0) {
            const int32_t needed = -prompt_tokens;
            if (needed <= 0 || needed > 32768) {
                return -1;
            }
            std::vector<llama_token> full_tokens(static_cast<size_t>(needed));
            const int32_t actual = llama_tokenize(vocab, prompt, static_cast<int32_t>(prompt_size),
                full_tokens.data(), needed, false, true);
            if (actual <= 0) {
                return -1;
            }
            if (actual <= max_prompt_tokens) {
                tokens.assign(full_tokens.begin(), full_tokens.begin() + actual);
            } else {
                const int32_t head_keep = std::min<int32_t>(256, max_prompt_tokens / 3);
                const int32_t tail_keep = max_prompt_tokens - head_keep;
                tokens.clear();
                tokens.insert(tokens.end(), full_tokens.begin(), full_tokens.begin() + head_keep);
                tokens.insert(tokens.end(), full_tokens.begin() + (actual - tail_keep), full_tokens.begin() + actual);
            }
            prompt_tokens = static_cast<int32_t>(tokens.size());
        }
        if (prompt_tokens <= 0 || llama_decode(context.get(), llama_batch_get_one(tokens.data(), prompt_tokens)) != 0) {
            return -1;
        }

        std::unique_ptr<llama_sampler, decltype(&llama_sampler_free)> sampler(
            llama_sampler_init_greedy(), llama_sampler_free);
        if (!sampler) {
            return -1;
        }
        std::string generated;
        for (int32_t index = 0; index < response_tokens && !cancelled(job); ++index) {
            llama_token token = llama_sampler_sample(sampler.get(), context.get(), -1);
            if (llama_vocab_is_eog(vocab, token)) {
                break;
            }
            char piece[1024];
            int32_t length = llama_token_to_piece(vocab, token, piece, sizeof(piece), 0, false);
            if (length < 0 || generated.size() + static_cast<size_t>(length) >= static_cast<size_t>(output_capacity)) {
                return -1;
            }
            generated.append(piece, length);
            if (index + 1 < response_tokens && llama_decode(context.get(), llama_batch_get_one(&token, 1)) != 0) {
                return -1;
            }
        }
        if (cancelled(job) || generated.empty()) {
            return -1;
        }
        std::memcpy(output, generated.data(), generated.size());
        output[generated.size()] = '\0';
        return static_cast<int32_t>(generated.size());
    } catch (...) {
        return -1;
    }
}
