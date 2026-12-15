package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * 纯原生 Android 自定义云端 AI 客户端（6 大协议 + 18 常见预设 + 完全自定义终结点）：
 * 仅发送当前报告脱敏聚合统计摘要至用户自行指定的终结点，绝不上传原始健康明细。
 */
final class CloudAiClient {
    enum Protocol {
        OPENAI("openai", "OpenAI Chat 兼容", "https://api.openai.com/v1", "gpt-4o-mini"),
        OPENAI_RESPONSES("openai_responses", "OpenAI Responses API", "https://api.openai.com/v1", "gpt-4.1-mini"),
        ANTHROPIC("anthropic", "Anthropic (Claude)", "https://api.anthropic.com/v1", "claude-3-7-sonnet-latest"),
        GEMINI("gemini", "Google Gemini", "https://generativelanguage.googleapis.com/v1beta", "gemini-2.5-flash"),
        AZURE_OPENAI("azure_openai", "Azure OpenAI", "https://YOUR-RESOURCE.openai.azure.com", "gpt-4o-mini"),
        OLLAMA("ollama", "Ollama 原生 (/api/chat)", "http://127.0.0.1:11434", "qwen2.5:7b");

        final String id;
        final String label;
        final String defaultUrl;
        final String defaultModel;

        Protocol(String id, String label, String defaultUrl, String defaultModel) {
            this.id = id;
            this.label = label;
            this.defaultUrl = defaultUrl;
            this.defaultModel = defaultModel;
        }

        static Protocol fromId(String id) {
            for (Protocol p : values()) {
                if (p.id.equals(id)) return p;
            }
            return OPENAI;
        }
    }

    static final class Preset {
        final String name;
        final Protocol protocol;
        final String baseUrl;
        final String model;

        Preset(String name, Protocol protocol, String baseUrl, String model) {
            this.name = name;
            this.protocol = protocol;
            this.baseUrl = baseUrl;
            this.model = model;
        }
    }

    static final Preset[] PRESETS = new Preset[] {
            new Preset("OpenAI (Chat)", Protocol.OPENAI, "https://api.openai.com/v1", "gpt-4o-mini"),
            new Preset("OpenAI (Responses)", Protocol.OPENAI_RESPONSES, "https://api.openai.com/v1", "gpt-4.1-mini"),
            new Preset("Claude (Anthropic)", Protocol.ANTHROPIC, "https://api.anthropic.com/v1", "claude-3-7-sonnet-latest"),
            new Preset("Google Gemini", Protocol.GEMINI, "https://generativelanguage.googleapis.com/v1beta", "gemini-2.5-flash"),
            new Preset("DeepSeek", Protocol.OPENAI, "https://api.deepseek.com/v1", "deepseek-chat"),
            new Preset("OpenRouter", Protocol.OPENAI, "https://openrouter.ai/api/v1", "openai/gpt-4o-mini"),
            new Preset("xAI (Grok)", Protocol.OPENAI, "https://api.x.ai/v1", "grok-3-mini"),
            new Preset("Groq", Protocol.OPENAI, "https://api.groq.com/openai/v1", "llama-3.3-70b-versatile"),
            new Preset("Mistral", Protocol.OPENAI, "https://api.mistral.ai/v1", "mistral-small-latest"),
            new Preset("Azure OpenAI", Protocol.AZURE_OPENAI,
                    "https://YOUR-RESOURCE.openai.azure.com/openai/deployments/gpt-4o-mini/chat/completions?api-version=2024-10-21",
                    "gpt-4o-mini"),
            new Preset("通义千问", Protocol.OPENAI, "https://dashscope.aliyuncs.com/compatible-mode/v1", "qwen-plus"),
            new Preset("Kimi (Moonshot)", Protocol.OPENAI, "https://api.moonshot.cn/v1", "moonshot-v1-8k"),
            new Preset("智谱 GLM", Protocol.OPENAI, "https://open.bigmodel.cn/api/paas/v4", "glm-4-flash"),
            new Preset("硅基流动", Protocol.OPENAI, "https://api.siliconflow.cn/v1", "Qwen/Qwen2.5-7B-Instruct"),
            new Preset("火山方舟 · 豆包", Protocol.OPENAI, "https://ark.cn-beijing.volces.com/api/v3", "doubao-1-5-pro-32k-250115"),
            new Preset("腾讯混元", Protocol.OPENAI, "https://api.hunyuan.cloud.tencent.com/v1", "hunyuan-turbo"),
            new Preset("Ollama (本机原生)", Protocol.OLLAMA, "http://127.0.0.1:11434", "qwen2.5:7b"),
            new Preset("LM Studio (本机)", Protocol.OPENAI, "http://127.0.0.1:1234/v1", "local-model")
    };

    static final class Config {
        final boolean enabled;
        final Protocol protocol;
        final String baseUrl;
        final String model;
        final String apiKey;

        Config(boolean enabled, Protocol protocol, String baseUrl, String model, String apiKey) {
            this.enabled = enabled;
            this.protocol = protocol;
            this.baseUrl = baseUrl == null ? "" : baseUrl.trim();
            this.model = model == null ? "" : model.trim();
            this.apiKey = apiKey == null ? "" : apiKey.trim();
        }

        boolean isReady() {
            return enabled && !model.isEmpty() && isValidEndpointUrl(baseUrl);
        }
    }

    static final class ChatMessage {
        final String role; // "user" | "assistant"
        final String content;
        final String meta;

        ChatMessage(String role, String content, String meta) {
            this.role = role;
            this.content = content;
            this.meta = meta;
        }
    }

    static final class Reply {
        final String text;
        final long elapsedMs;
        final String model;

        Reply(String text, long elapsedMs, String model) {
            this.text = text;
            this.elapsedMs = elapsedMs;
            this.model = model;
        }
    }

    private static final String PREF_NAME = "podhours_cloud_ai";
    private static final String KEY_ALIAS = "podhours.cloudai.apikey.v1";
    private static final String KEY_API_PLAIN = "apiKey";
    private static final String KEY_API_ENC = "apiKeyEnc";
    private final SharedPreferences prefs;

    CloudAiClient(Context context) {
        this.prefs = context.getApplicationContext().getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
    }

    Config loadConfig() {
        String apiKey = loadProtectedApiKey();
        return new Config(
                prefs.getBoolean("enabled", false),
                Protocol.fromId(prefs.getString("protocol", Protocol.OPENAI.id)),
                prefs.getString("baseUrl", ""),
                prefs.getString("model", ""),
                apiKey
        );
    }

    void saveConfig(Config cfg) {
        SharedPreferences.Editor editor = prefs.edit()
                .putBoolean("enabled", cfg.enabled)
                .putString("protocol", cfg.protocol.id)
                .putString("baseUrl", cfg.baseUrl)
                .putString("model", cfg.model)
                .remove(KEY_API_PLAIN);
        if (cfg.apiKey.isEmpty()) {
            editor.remove(KEY_API_ENC);
        } else {
            String encrypted = encryptApiKey(cfg.apiKey);
            if (encrypted != null) {
                editor.putString(KEY_API_ENC, encrypted);
            } else {
                throw new IllegalStateException("AndroidKeyStore 不可用，无法安全保存 API Key");
            }
        }
        editor.apply();
    }

    void clearConfig() {
        prefs.edit().clear().apply();
    }

    /** 使用 AndroidKeyStore AES-256-GCM 保护 API Key；自动迁移旧版明文配置并删除明文键。 */
    private String loadProtectedApiKey() {
        String enc = prefs.getString(KEY_API_ENC, "");
        if (!enc.isEmpty()) {
            String decrypted = decryptApiKey(enc);
            if (decrypted != null) return decrypted;
        }
        String legacyPlain = prefs.getString(KEY_API_PLAIN, "");
        if (!legacyPlain.isEmpty()) {
            String migrated = encryptApiKey(legacyPlain);
            if (migrated != null) {
                prefs.edit().putString(KEY_API_ENC, migrated).remove(KEY_API_PLAIN).apply();
            }
            return legacyPlain;
        }
        return "";
    }

    private static SecretKey getOrCreateKey(boolean create) throws Exception {
        KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
        ks.load(null);
        SecretKey existing = (SecretKey) ks.getKey(KEY_ALIAS, null);
        if (existing != null || !create) return existing;
        KeyGenerator gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(
                KEY_ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build());
        return gen.generateKey();
    }

    private static String encryptApiKey(String plain) {
        try {
            SecretKey key = getOrCreateKey(true);
            if (key == null) return null;
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, key);
            byte[] iv = cipher.getIV();
            byte[] cipherText = cipher.doFinal(plain.getBytes(StandardCharsets.UTF_8));
            return Base64.encodeToString(iv, Base64.NO_WRAP) + ":" + Base64.encodeToString(cipherText, Base64.NO_WRAP);
        } catch (Exception ignored) {
            return null;
        }
    }

    private static String decryptApiKey(String encoded) {
        try {
            int sep = encoded.indexOf(':');
            if (sep <= 0 || sep >= encoded.length() - 1) return null;
            SecretKey key = getOrCreateKey(false);
            if (key == null) return null;
            byte[] iv = Base64.decode(encoded.substring(0, sep), Base64.NO_WRAP);
            byte[] cipherText = Base64.decode(encoded.substring(sep + 1), Base64.NO_WRAP);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(128, iv));
            return new String(cipher.doFinal(cipherText), StandardCharsets.UTF_8);
        } catch (Exception ignored) {
            return null;
        }
    }

    static String extractHost(String raw) {
        if (raw == null || raw.trim().isEmpty()) return "";
        try {
            String host = URI.create(raw.trim()).getHost();
            return host == null ? "" : host.toLowerCase(Locale.ROOT);
        } catch (Exception ignored) {
            return "";
        }
    }

    static boolean isValidEndpointUrl(String raw) {
        if (raw == null || raw.trim().isEmpty()) return false;
        try {
            URI uri = URI.create(raw.trim());
            String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase(Locale.ROOT);
            String host = uri.getHost() == null ? "" : uri.getHost().toLowerCase(Locale.ROOT);
            if (host.isEmpty()) return false;
            if ("https".equals(scheme)) return true;
            if ("http".equals(scheme)) {
                return "localhost".equals(host) || "127.0.0.1".equals(host) || "::1".equals(host)
                        || host.startsWith("192.168.") || host.startsWith("10.") || host.endsWith(".local");
            }
            return false;
        } catch (Exception ignored) {
            return false;
        }
    }

    static String buildReportSummary(ListeningModels.Report report) {
        double totalMin = report.totalSeconds / 60.0;
        double dailyMin = report.activeDays > 0 ? totalMin / report.activeDays : 0;
        String topDev = report.devices.isEmpty() ? "常用耳机" : report.devices.get(0).name;
        return String.format(
                Locale.US,
                "TotalMinutes=%.1f, ActiveDays=%d, DailyAvgMinutes=%.1f, Sessions=%d, AvgDb=%.1f, PeakDb=%.1f, HighDbPct=%d%%, WhoPct=%d%%, BestStreak=%dd, PrimaryDevice=%s, DeviceCount=%d",
                totalMin, report.activeDays, dailyMin, report.sessionCount, report.avgDb, report.peakDb,
                report.highDbPct, report.whoPct, report.bestStreak, topDev, report.devices.size()
        );
    }

    Reply testConnection(Config cfg) throws Exception {
        List<ChatMessage> msgs = new ArrayList<>();
        msgs.add(new ChatMessage("user", "ping", ""));
        return send(cfg, "Reply with only OK.", msgs, 24);
    }

    Reply generateInsight(Config cfg, ListeningModels.Report report) throws Exception {
        String system = "你是 PodHours 耳机聆听与护耳分析助手。请严格根据提供的脱敏统计汇总，用简体中文输出 3–4 条结构清晰、可执行的深度洞察（聆听节律、护耳音量评估、护耳建议），不要编造数据，非医疗诊断。";
        List<ChatMessage> msgs = new ArrayList<>();
        msgs.add(new ChatMessage("user", buildReportSummary(report), ""));
        return send(cfg, system, msgs, 700);
    }

    Reply chat(Config cfg, ListeningModels.Report report, List<ChatMessage> history) throws Exception {
        String system = "你是 PodHours 对话式聆听分析顾问。以下是用户当前聆听报告的脱敏汇总统计（无原始明细）：\n"
                + buildReportSummary(report)
                + "\n请严格依据以上数字用简体中文回答问题，给出实用温和的护耳与习惯建议，非医疗诊断。";
        int start = Math.max(0, history.size() - 12);
        return send(cfg, system, history.subList(start, history.size()), 900);
    }

    Reply send(Config cfg, String systemPrompt, List<ChatMessage> messages, int maxTokens) throws Exception {
        if (!isValidEndpointUrl(cfg.baseUrl)) {
            throw new IllegalArgumentException("请输入有效的 HTTPS 终结点地址（或本机 http://127.0.0.1 地址）。");
        }
        if (cfg.model.isEmpty()) {
            throw new IllegalArgumentException("请先填写模型名称。");
        }

        String base = cfg.baseUrl.replaceAll("/+$", "");
        String targetUrl;
        JSONObject payload = new JSONObject();
        String authHeaderName = null;
        String authHeaderVal = null;

        switch (cfg.protocol) {
            case OPENAI_RESPONSES: {
                targetUrl = base.endsWith("/responses") ? base : base + "/responses";
                JSONArray input = new JSONArray();
                for (ChatMessage m : messages) {
                    input.put(new JSONObject().put("role", m.role).put("content", m.content));
                }
                payload.put("model", cfg.model).put("instructions", systemPrompt)
                        .put("input", input).put("temperature", 0.4).put("max_output_tokens", maxTokens);
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "Authorization";
                    authHeaderVal = "Bearer " + cfg.apiKey;
                }
                break;
            }
            case ANTHROPIC: {
                targetUrl = base.endsWith("/messages") ? base : base + "/messages";
                JSONArray arr = new JSONArray();
                for (ChatMessage m : messages) {
                    arr.put(new JSONObject().put("role", m.role).put("content", m.content));
                }
                payload.put("model", cfg.model).put("system", systemPrompt)
                        .put("messages", arr).put("max_tokens", maxTokens).put("temperature", 0.4);
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "x-api-key";
                    authHeaderVal = cfg.apiKey;
                }
                break;
            }
            case GEMINI: {
                String encoded = URLEncoder.encode(cfg.model, "UTF-8").replace("+", "%20");
                targetUrl = base.contains(":generateContent")
                        ? base
                        : base + "/models/" + encoded + ":generateContent";
                JSONArray contents = new JSONArray();
                for (ChatMessage m : messages) {
                    JSONArray parts = new JSONArray().put(new JSONObject().put("text", m.content));
                    contents.put(new JSONObject().put("role", "user".equals(m.role) ? "user" : "model").put("parts", parts));
                }
                payload.put("systemInstruction", new JSONObject().put("parts", new JSONArray().put(new JSONObject().put("text", systemPrompt))))
                        .put("contents", contents)
                        .put("generationConfig", new JSONObject().put("temperature", 0.4).put("maxOutputTokens", maxTokens));
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "x-goog-api-key";
                    authHeaderVal = cfg.apiKey;
                }
                break;
            }
            case AZURE_OPENAI: {
                String encoded = URLEncoder.encode(cfg.model, "UTF-8").replace("+", "%20");
                targetUrl = base.contains("/chat/completions")
                        ? base
                        : base + "/openai/deployments/" + encoded + "/chat/completions?api-version=2024-10-21";
                payload.put("messages", buildOpenAiMessages(systemPrompt, messages))
                        .put("temperature", 0.4).put("max_tokens", maxTokens);
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "api-key";
                    authHeaderVal = cfg.apiKey;
                }
                break;
            }
            case OLLAMA: {
                targetUrl = base.endsWith("/api/chat") ? base : base + "/api/chat";
                payload.put("model", cfg.model).put("messages", buildOpenAiMessages(systemPrompt, messages))
                        .put("stream", false)
                        .put("options", new JSONObject().put("temperature", 0.4).put("num_predict", maxTokens));
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "Authorization";
                    authHeaderVal = "Bearer " + cfg.apiKey;
                }
                break;
            }
            default: {
                targetUrl = base.endsWith("/chat/completions") ? base : base + "/chat/completions";
                payload.put("model", cfg.model).put("messages", buildOpenAiMessages(systemPrompt, messages))
                        .put("temperature", 0.4).put("max_tokens", maxTokens);
                if (!cfg.apiKey.isEmpty()) {
                    authHeaderName = "Authorization";
                    authHeaderVal = "Bearer " + cfg.apiKey;
                }
                break;
            }
        }

        long started = System.currentTimeMillis();
        HttpURLConnection conn = (HttpURLConnection) new URL(targetUrl).openConnection();
        conn.setRequestMethod("POST");
        conn.setConnectTimeout(20_000);
        conn.setReadTimeout(60_000);
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/json; charset=utf-8");
        if (authHeaderName != null) conn.setRequestProperty(authHeaderName, authHeaderVal);
        if (cfg.protocol == Protocol.ANTHROPIC) conn.setRequestProperty("anthropic-version", "2023-06-01");

        byte[] bytes = payload.toString().getBytes(StandardCharsets.UTF_8);
        try (OutputStream os = conn.getOutputStream()) {
            os.write(bytes);
        }

        int status = conn.getResponseCode();
        InputStream stream = status >= 200 && status < 300 ? conn.getInputStream() : conn.getErrorStream();
        String raw = readStream(stream);
        conn.disconnect();
        long elapsed = Math.max(1L, System.currentTimeMillis() - started);

        if (status < 200 || status >= 300) {
            throw new IllegalStateException("HTTP " + status + (raw.isEmpty() ? "" : ": " + raw.substring(0, Math.min(140, raw.length()))));
        }

        String text = parseResponseText(cfg.protocol, new JSONObject(raw)).trim();
        if (text.isEmpty()) throw new IllegalStateException("云端 AI 返回空内容，请检查模型名与接口协议。");
        return new Reply(text, elapsed, cfg.model);
    }

    private static JSONArray buildOpenAiMessages(String systemPrompt, List<ChatMessage> messages) throws Exception {
        JSONArray arr = new JSONArray();
        arr.put(new JSONObject().put("role", "system").put("content", systemPrompt));
        for (ChatMessage m : messages) {
            arr.put(new JSONObject().put("role", m.role).put("content", m.content));
        }
        return arr;
    }

    private static String parseResponseText(Protocol protocol, JSONObject root) {
        if (protocol == Protocol.OPENAI_RESPONSES) {
            String direct = root.optString("output_text", "");
            if (!direct.isEmpty()) return direct;
            JSONArray outputs = root.optJSONArray("output");
            StringBuilder sb = new StringBuilder();
            if (outputs != null) {
                for (int i = 0; i < outputs.length(); i++) {
                    JSONArray contents = outputs.optJSONObject(i) != null ? outputs.optJSONObject(i).optJSONArray("content") : null;
                    if (contents != null) {
                        for (int j = 0; j < contents.length(); j++) {
                            String piece = contents.optJSONObject(j) != null ? contents.optJSONObject(j).optString("text", "") : "";
                            if (!piece.isEmpty()) {
                                if (sb.length() > 0) sb.append('\n');
                                sb.append(piece);
                            }
                        }
                    }
                }
            }
            return sb.toString();
        }
        if (protocol == Protocol.ANTHROPIC) {
            JSONArray blocks = root.optJSONArray("content");
            StringBuilder sb = new StringBuilder();
            if (blocks != null) {
                for (int i = 0; i < blocks.length(); i++) {
                    String piece = blocks.optJSONObject(i) != null ? blocks.optJSONObject(i).optString("text", "") : "";
                    if (!piece.isEmpty()) {
                        if (sb.length() > 0) sb.append('\n');
                        sb.append(piece);
                    }
                }
            }
            return sb.toString();
        }
        if (protocol == Protocol.GEMINI) {
            JSONArray cands = root.optJSONArray("candidates");
            if (cands != null && cands.length() > 0) {
                JSONObject content = cands.optJSONObject(0) != null ? cands.optJSONObject(0).optJSONObject("content") : null;
                JSONArray parts = content != null ? content.optJSONArray("parts") : null;
                StringBuilder sb = new StringBuilder();
                if (parts != null) {
                    for (int i = 0; i < parts.length(); i++) {
                        if (parts.optJSONObject(i) != null) sb.append(parts.optJSONObject(i).optString("text", ""));
                    }
                }
                return sb.toString();
            }
            return "";
        }
        if (protocol == Protocol.OLLAMA) {
            JSONObject msg = root.optJSONObject("message");
            if (msg != null) return msg.optString("content", "");
            return root.optString("response", "");
        }
        JSONArray choices = root.optJSONArray("choices");
        if (choices != null && choices.length() > 0) {
            JSONObject first = choices.optJSONObject(0);
            if (first != null) {
                JSONObject msg = first.optJSONObject("message");
                if (msg != null) return msg.optString("content", "");
                return first.optString("text", "");
            }
        }
        return "";
    }

    private static String readStream(InputStream stream) throws Exception {
        if (stream == null) return "";
        StringBuilder sb = new StringBuilder();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(stream, StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line).append('\n');
                if (sb.length() > 512_000) break;
            }
        }
        return sb.toString();
    }
}
