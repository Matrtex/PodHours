#ifndef PODSSTATS_OFFLINE_MODEL_H
#define PODSSTATS_OFFLINE_MODEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct PodsStatsModelJob PodsStatsModelJob;

PodsStatsModelJob *pods_stats_model_job_create(void);
void pods_stats_model_job_cancel(PodsStatsModelJob *job);
void pods_stats_model_job_free(PodsStatsModelJob *job);
int32_t pods_stats_model_generate(PodsStatsModelJob *job, const char *model_path, const char *prompt,
                                 char *output, int32_t output_capacity);

#ifdef __cplusplus
}
#endif
#endif
