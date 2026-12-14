// 耳机工具箱视图：6 项声学与护理测试、本机音频输出探测与 WHO 安全聆听预算
const TOOL_MODES = [
  ['noise-check', '降噪对比', true],
  ['fit-check', '耳塞贴合', false],
  ['care-check', '除尘护理', false],
  ['hearing-check', '听力极限', false],
  ['spatial-check', '空间声场', false],
  ['soundscape-check', '冬日音景', false],
];

const SOUNDSCAPE_TRACKS = [
  ['wind', '❄️', '冬夜寒风', 35],
  ['rain', '🌧️', '玻璃窗雨滴', 45],
  ['fire', '🔥', '壁炉木柴', 25],
  ['train', '🚆', '夜间列车', 0],
  ['pink', '☕', '舒缓粉噪', 15],
];

export default function ToolsView() {
  return (
    <section id="tools" className="container app-view page-section" aria-labelledby="tools-title" tabIndex={-1} hidden>
      <header className="section-header">
        <h2 id="tools-title">耳机工具</h2>
        <div className="listening-break" id="listening-break" hidden>
          <button type="button" id="break-toggle" aria-describedby="break-time">
            <span className="break-dial" aria-hidden="true">
              <span className="break-wave">
                <i />
                <i />
                <i />
                <i />
                <i />
              </span>
              <span id="break-time" dir="ltr" />
            </span>
            <span id="break-action">休息一分钟</span>
          </button>
          <button type="button" id="break-reset" hidden>
            重置
          </button>
          <span className="visually-hidden" id="break-status" role="status" />
        </div>
      </header>
      <div className="tool-layout">
        <div className="tool-panels glass-panel">
          <div className="segmented" role="group" aria-labelledby="tools-title" id="tool-modes">
            {TOOL_MODES.map(([id, label, pressed]) => (
              <button key={id} type="button" aria-controls={id} aria-pressed={String(pressed)}>
                {label}
              </button>
            ))}
          </div>

          <section id="noise-check" className="tool-check" aria-labelledby="noise-title">
            <h3 id="noise-title">降噪对比</h3>
            <p>保持环境声稳定，暂停音乐，按顺序手动切换耳机模式。</p>
            <p className="muted" id="noise-scale">
              按听到的环境声评分，0 最安静，10 最响。
            </p>
            <fieldset id="anc-off" aria-describedby="noise-scale">
              <legend>关闭降噪</legend>
            </fieldset>
            <fieldset id="anc-on" aria-describedby="noise-scale" disabled>
              <legend>开启降噪</legend>
            </fieldset>
            <p id="noise-result" role="status" />
            <button type="button" id="noise-reset" className="button button-secondary button-small" disabled>
              重新测试
            </button>
          </section>

          <section id="fit-check" className="tool-check" aria-labelledby="fit-title" hidden>
            <h3 id="fit-title">耳塞贴合</h3>
            <p>分别试听两侧的低音，轻调耳塞，比较低音是否饱满、佩戴是否稳固。</p>
            <p className="muted">确认耳机已连接，调低音量，关闭单声道音频。</p>
            <label className="tool-checkbox">
              <input type="checkbox" id="confirm-audio" autoComplete="off" />
              {' 我已确认输出和音量'}
            </label>
            <div className="fit-channels">
              <fieldset data-ear="left" className="ear-glass-box">
                <legend>左耳</legend>
                <button type="button" className="button button-primary" disabled>
                  试听左耳
                </button>
              </fieldset>
              <fieldset data-ear="right" className="ear-glass-box">
                <legend>右耳</legend>
                <button type="button" className="button button-primary" disabled>
                  试听右耳
                </button>
              </fieldset>
            </div>
            <div className="tool-actions">
              <button type="button" id="stop-sample" className="button button-secondary button-small" disabled>
                停止播放
              </button>
              <button type="button" id="fit-reset" className="button button-quiet button-small">
                重新测试
              </button>
              <p id="sample-status" className="status-message" role="status" />
            </div>
            <p id="fit-result" role="status" />
            <a href="https://support.apple.com/119849" target="_blank" rel="noopener noreferrer">
              AirPods Pro 官方贴合度测试
            </a>
          </section>

          <section id="care-check" className="tool-check" aria-labelledby="care-title" hidden>
            <h3 id="care-title">除尘护理</h3>
            <p className="muted">扫频用于检查杂音，清除灰尘仍需手动清洁。</p>
            <div className="care-subcard">
              <label className="tool-checkbox">
                <input type="checkbox" id="confirm-sweep" autoComplete="off" />
                {' 我已取下耳机并调低音量'}
              </label>
              <div className="tool-actions">
                <button type="button" id="start-sweep" className="button button-secondary button-small" disabled>
                  轻柔扫频
                </button>
                <button type="button" id="stop-sweep" className="button button-secondary button-small" disabled>
                  停止播放
                </button>
                <p id="sweep-status" className="status-message" role="status" />
              </div>
            </div>
            <div className="care-steps-list">
              <label className="tool-checkbox">
                <input type="checkbox" />
                {' 取下耳机，断开电源，检查耳塞和网罩。'}
              </label>
              <label className="tool-checkbox">
                <input type="checkbox" />
                {' 按厂商说明用柔软的干布清除表面灰尘，避免尖锐工具。'}
              </label>
              <label className="tool-checkbox">
                <input type="checkbox" />
                {' 确认完全干燥后装回耳塞，再连接耳机。'}
              </label>
            </div>
            <div className="tool-actions">
              <button type="button" id="save-care" className="button button-primary button-small" disabled>
                记录本次护理
              </button>
              <button type="button" id="recheck-fit" className="button button-secondary button-small">
                清洁后复听
              </button>
            </div>
            <div id="care-history" role="status" hidden>
              <span id="care-date" />
              <button type="button" id="forget-care" className="button button-quiet button-small">
                清除护理记录
              </button>
            </div>
            <p id="care-status" className="status-message" role="status" />
            <a href="https://support.apple.com/102672" target="_blank" rel="noopener noreferrer">
              AirPods 清洁指南
            </a>
          </section>

          <section id="hearing-check" className="tool-check" aria-labelledby="hearing-title" hidden>
            <h3 id="hearing-title">高频听力极限与听觉年龄测验</h3>
            <p className="muted">
              纯音频率覆盖 6 kHz 至 20 kHz，请在安静环境中调低设备音量后测试。结果仅供日常参考，非医疗诊断。
            </p>
            <label className="tool-checkbox">
              <input type="checkbox" id="confirm-hearing" autoComplete="off" />
              {' 我已佩戴耳机并将系统音量调至舒适低档'}
            </label>
            <div className="lab-slider-panel">
              <div className="lab-readout-row">
                <span className="muted">当前纯音频率</span>
                <strong id="hearing-freq-label" className="lab-big-readout" dir="ltr">
                  6,000 Hz
                </strong>
              </div>
              <input
                id="hearing-freq"
                className="lab-range"
                type="range"
                min="6000"
                max="20000"
                step="50"
                defaultValue="6000"
                aria-label="纯音频率"
              />
            </div>
            <div className="tool-actions">
              <button type="button" id="hearing-sweep-start" className="button button-primary button-small" disabled>
                开始自动扫频
              </button>
              <button type="button" id="hearing-lock" className="button button-secondary button-small" disabled>
                我听不到了 · 定格频率
              </button>
              <button type="button" id="hearing-stop" className="button button-quiet button-small" disabled>
                停止播放
              </button>
            </div>
            <p id="hearing-status" className="status-message" role="status" />
            <p id="hearing-result" className="lab-result-pill" role="status" hidden />
          </section>

          <section id="spatial-check" className="tool-check" aria-labelledby="spatial-title" hidden>
            <h3 id="spatial-title">360° 空间声场盲测雷达</h3>
            <p className="muted">通过双耳 HRTF 空间化在 8 个方位敲响轻铃，测试你的立体声声场与左右定位准确度。</p>
            <div className="spatial-stage">
              <div id="spatial-radar" className="spatial-radar" role="group" aria-label="360° 声场方位选择">
                <div className="spatial-center-head" aria-hidden="true">
                  🎧
                </div>
              </div>
            </div>
            <div className="tool-actions">
              <button type="button" id="spatial-start" className="button button-primary button-small">
                开始盲测
              </button>
              <button type="button" id="spatial-replay" className="button button-secondary button-small" disabled>
                重听当前方位
              </button>
            </div>
            <p id="spatial-status" className="status-message" role="status" />
            <p id="spatial-score" className="lab-result-pill" role="status" hidden />
          </section>

          <section id="soundscape-check" className="tool-check" aria-labelledby="soundscape-title" hidden>
            <h3 id="soundscape-title">专注白噪音 &amp; 冬日音景混音台</h3>
            <p className="muted">纯浏览器 Web Audio 实时物理合成，无需下载大型音频；适合配戴耳机专注或助眠。</p>
            <div className="soundscape-presets">
              <button type="button" className="button button-secondary button-small" data-sound-preset="winter">
                <span aria-hidden="true">❄️</span> <span>冬夜壁炉</span>
              </button>
              <button type="button" className="button button-secondary button-small" data-sound-preset="rainy">
                <span aria-hidden="true">🌧️</span> <span>雨窗专注</span>
              </button>
              <button type="button" className="button button-secondary button-small" data-sound-preset="train">
                <span aria-hidden="true">🚆</span> <span>夜间列车</span>
              </button>
            </div>
            <div className="soundscape-tracks">
              {SOUNDSCAPE_TRACKS.map(([track, emoji, label, val]) => (
                <label key={track} className="sound-track-row">
                  <span>
                    <span aria-hidden="true">{emoji}</span> <span>{label}</span>
                  </span>
                  <input
                    type="range"
                    className="lab-range"
                    min="0"
                    max="100"
                    defaultValue={val}
                    data-sound-track={track}
                    aria-label={label}
                    aria-valuetext={`${val}%`}
                  />
                </label>
              ))}
            </div>
            <div className="soundscape-controls">
              <select id="soundscape-timer" aria-label="专注倒计时" defaultValue="0">
                <option value="0">不限时</option>
                <option value="15">15 分钟专注</option>
                <option value="25">25 分钟番茄</option>
                <option value="45">45 分钟深度</option>
              </select>
              <button
                type="button"
                id="soundscape-toggle"
                className="button button-primary button-small"
                aria-pressed="false"
              >
                播放冬日音景
              </button>
              <span id="soundscape-countdown" className="soundscape-countdown" dir="ltr" hidden />
            </div>
            <p id="soundscape-status" className="status-message" role="status" />
          </section>
        </div>

        <div className="tool-aside-col">
          <aside className="tool-devices glass-panel" aria-labelledby="outputs-title">
            <div className="tool-devices-info">
              <h3 id="outputs-title">本机与音频输出</h3>
              <div role="status" className="tool-output-status">
                <strong id="tool-host" dir="auto" />
                <p id="tool-output" />
                <p id="tool-available" className="muted" />
              </div>
            </div>
            <div className="tool-actions">
              <button type="button" className="button button-secondary button-small" id="scan-outputs">
                <svg
                  aria-hidden="true"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M3 12a9 9 0 0 1 9-9 9 9 0 0 1 6.74 3.03L21 9m0-6v6h-6m6 3a9 9 0 0 1-9 9 9 9 0 0 1-6.74-3.03L3 15m6 0H3v6" />
                </svg>
                {' 检测设备'}
              </button>
              <button type="button" className="button button-secondary button-small" id="choose-output" hidden>
                选择输出
              </button>
              <button type="button" className="button button-secondary button-small" id="tool-bluetooth" hidden>
                蓝牙设置
              </button>
              <button type="button" className="button button-secondary button-small" id="tool-find" hidden>
                查找设备
              </button>
              <a
                href="https://www.icloud.com/find/"
                className="button button-secondary button-small"
                target="_blank"
                rel="noopener noreferrer"
              >
                查找 AirPods
              </a>
            </div>
            <p id="output-status" className="status-message" role="status" />
          </aside>

          <aside id="who-budget-card" className="glass-panel who-budget-card" aria-labelledby="who-budget-title">
            <h3 id="who-budget-title">WHO 每日安全聆听预算</h3>
            <div className="lab-readout-row">
              <span className="muted">日常估算音量</span>
              <strong id="who-db-value" dir="ltr">
                75 dB
              </strong>
            </div>
            <input
              id="who-db-slider"
              className="lab-range"
              type="range"
              min="65"
              max="100"
              step="1"
              defaultValue="75"
              aria-label="日常估算音量"
            />
            <div className="who-safety-track" aria-hidden="true">
              <div id="who-safety-fill" className="who-safety-fill" />
            </div>
            <dl className="who-stats-dl">
              <div>
                <dt>今日建议上限</dt>
                <dd id="who-daily-allowance" />
              </div>
              <div>
                <dt>每周上限</dt>
                <dd id="who-weekly-allowance" />
              </div>
            </dl>
            <p id="who-db-tip" className="muted" />
          </aside>
        </div>
      </div>
    </section>
  );
}
