/* White Note ses işleyicisi (AudioWorklet): mikrofon için gürültü kapısı.
   Ses işleme kendi iş parçacığında çalışır; sekme arka planda kalsa da yavaşlamaz.
   - esik  : kapının açılacağı ses düzeyi (0..1, RMS). Altındaki sesler (klavye, fan, oda sesi) kısılır.
   - etkin : 1 ise kapı çalışır; 0 ise ses olduğu gibi geçer (yalnız düzey ölçülür).
   Konuşma bitince kapı hemen kapanmaz (250 ms tutulur), kelime sonları kesilmez. Açılış ~5 ms, kapanış ~90 ms yumuşar.
   Her ~50 ms'de ana sayfaya düzey gönderilir: { d: zarf (0..1), a: kapı açık mı }. */
class WnKapi extends AudioWorkletProcessor {
  static get parameterDescriptors() {
    return [
      { name: 'esik', defaultValue: 0.003, minValue: 0, maxValue: 1, automationRate: 'k-rate' },
      { name: 'etkin', defaultValue: 0, minValue: 0, maxValue: 1, automationRate: 'k-rate' }
    ];
  }
  constructor() {
    super();
    this.zarf = 0;        // düzeyin zarfı (hızlı yükselir, yavaş düşer)
    this.kazanc = 1;      // şu anki kapı kazancı
    this.tut = 0;         // kapının açık tutulacağı kalan örnek sayısı
    this.sayac = 0;
    this.atak = 1 - Math.exp(-1 / (sampleRate * 0.005));
    this.birak = 1 - Math.exp(-1 / (sampleRate * 0.09));
  }
  process(girisler, cikislar, p) {
    const giris = girisler[0], cikis = cikislar[0];
    if (!cikis || !cikis.length) return true;
    const n = cikis[0].length;
    if (!giris || !giris.length) {   // kaynak yok (mikrofon değişiyor): sessizlik
      for (const k of cikis) k.fill(0);
      return true;
    }
    let top = 0;
    for (const k of giris) for (let i = 0; i < n; i++) top += k[i] * k[i];
    const rms = Math.sqrt(top / (n * giris.length));
    this.zarf = rms > this.zarf ? rms : this.zarf * 0.96 + rms * 0.04;
    const etkin = p.etkin[0] >= 0.5, esik = p.esik[0];
    let hedef = 1;
    if (etkin) {
      if (this.zarf >= esik) this.tut = sampleRate * 0.25;
      else this.tut = Math.max(0, this.tut - n);
      hedef = this.tut > 0 ? 1 : 0;
    }
    let g = this.kazanc;
    const k0 = giris[0];
    for (let c = 0; c < cikis.length; c++) {
      const o = cikis[c], gk = giris[c] || k0;
      g = this.kazanc;
      for (let i = 0; i < n; i++) {
        g += (hedef - g) * (hedef > g ? this.atak : this.birak);
        o[i] = gk[i] * g;
      }
    }
    this.kazanc = g;
    if ((this.sayac += n) >= sampleRate * 0.05) {
      this.sayac = 0;
      this.port.postMessage({ d: this.zarf, a: !etkin || this.tut > 0 });
    }
    return true;
  }
}
registerProcessor('wn-kapi', WnKapi);
