// 每次只生成两秒音频，贴合检查隔离左右声道，护理扫频同时播放两侧。
function sample(context, mode) {
  const rate = context.sampleRate;
  const buffer = context.createBuffer(2, rate * 2, rate);
  const channel = buffer.getChannelData(mode === 'right' ? 1 : 0);
  const sweepRate = mode === 'sweep' ? 180 : 19;
  for (let i = 0; i < channel.length; i++) {
    const time = i / rate;
    const fade = Math.min(1, time / 0.06, (2 - time) / 0.1);
    channel[i] = 0.035 * fade * Math.sin(2 * Math.PI * (105 * time + sweepRate * time * time));
  }
  if (mode === 'sweep') buffer.getChannelData(1).set(channel);
  return buffer;
}

export class HeadphonePlayer {
  #context;
  #timeout;

  stop() {
    const context = this.#context;
    this.#context = undefined;
    clearTimeout(this.#timeout);
    if (context && context.state !== 'closed') void context.close();
  }

  play(mode, sinkId, onEnd, onError) {
    this.stop();
    let context;
    try {
      context = new AudioContext();
    } catch {
      onError();
      return;
    }
    this.#context = context;
    // 设备切换或页面离开后，等待授权中的旧播放请求也必须失效。
    const finish = (callback) => {
      if (this.#context !== context) return;
      this.stop();
      callback();
    };
    this.#timeout = setTimeout(() => finish(onError), 5000);
    const start = async () => {
      if (sinkId) await context.setSinkId(sinkId);
      if (this.#context !== context) return;
      await context.resume();
      if (this.#context !== context) return;
      const source = context.createBufferSource();
      source.buffer = sample(context, mode);
      source.connect(context.destination);
      source.onended = () => finish(onEnd);
      source.start();
    };
    start().catch(() => finish(onError));
  }
}
