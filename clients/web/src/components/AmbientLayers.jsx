// 全局背景光晕、冬季飘雪画布、异形屏安全区预览框与无障碍跳转链接
export default function AmbientLayers() {
  return (
    <>
      <div className="ambient-backdrop" aria-hidden="true" />
      <canvas id="winter-canvas" className="winter-canvas" aria-hidden="true" hidden />
      <div id="safe-area-preview-frame" className="safe-area-preview-frame" aria-hidden="true" hidden />
      <a className="skip-link" href="#main">
        跳到主要内容
      </a>
    </>
  );
}
