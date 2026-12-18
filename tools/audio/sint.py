"""Síntese de som com numpy: osciladores, ruído filtrado, modos de ressonância, reverberação e gravação em OGG.
Usado por gerar_efeitos.py e gerar_musicas.py. Roda no Python do Blender, que já traz o numpy:
    blender -b --python tools/audio/gerar_efeitos.py"""
import numpy as np, subprocess, tempfile, wave, os

SR = 44100
TAU = 2 * np.pi


def n_de(d):
    return max(int(d * SR), 1)


def tempo(d):
    return np.arange(n_de(d)) / SR


def rng(sem):
    return np.random.default_rng(abs(hash(sem)) % (2 ** 32) if not isinstance(sem, int) else sem)


def semente(*partes):
    """Semente estável entre execuções (hash() do Python muda a cada vez)."""
    h = 2166136261
    for c in '|'.join(str(p) for p in partes).encode():
        h = ((h ^ c) * 16777619) & 0xffffffff
    return h


# --- Envelopes ---

def decai(d, queda, ataque=0.002):
    t = tempo(d)
    return np.minimum(t / max(ataque, 1e-5), 1.0) * np.exp(-t * queda)


def sino(d, pico=0.5, forma=2.0):
    """Sobe até `pico` (fração da duração) e desce."""
    u = np.linspace(0, 1, n_de(d), endpoint=False)
    return np.where(u < pico, (u / pico) ** forma, ((1 - u) / (1 - pico)) ** forma)


def adsr(d, a=.01, dc=.1, s=.7, r=.1):
    n = n_de(d); t = np.arange(n) / SR
    e = np.where(t < a, t / a, s + (1 - s) * np.exp(-(t - a) / max(dc, 1e-4) * 3))
    fim = np.clip((d - t) / max(r, 1e-4), 0, 1)
    return e * fim


def rampa(v0, v1, d, curva=1.0):
    u = np.linspace(0, 1, n_de(d), endpoint=False) ** curva
    return v0 + (v1 - v0) * u


def rampa_exp(f0, f1, d, curva=1.0):
    u = np.linspace(0, 1, n_de(d), endpoint=False) ** curva
    return f0 * (f1 / f0) ** u


# --- Fontes ---

def seno(freq, d=None, fase=0.0):
    """freq: número (com d) ou vetor de frequências por amostra."""
    if np.isscalar(freq):
        return np.sin(TAU * freq * tempo(d) + fase)
    return np.sin(TAU * np.cumsum(freq) / SR + fase)


def serra(freq, d=None, harm=24):
    f = np.full(n_de(d), float(freq)) if np.isscalar(freq) else freq
    fase = TAU * np.cumsum(f) / SR
    y = np.zeros(len(f))
    for k in range(1, harm + 1):
        y += np.where(f * k < SR * .45, np.sin(fase * k) / k, 0.0)
    return y * .6


def quadrada(freq, d=None, harm=24, largura=.5):
    f = np.full(n_de(d), float(freq)) if np.isscalar(freq) else freq
    fase = TAU * np.cumsum(f) / SR
    y = np.zeros(len(f))
    for k in range(1, harm + 1):
        y += np.where(f * k < SR * .45, np.sin(fase * k) * np.sin(np.pi * k * largura) / k, 0.0)
    return y


def fm(port, mod, indice, d):
    """indice: número ou envelope."""
    t = tempo(d)
    return np.sin(TAU * port * t + indice * np.sin(TAU * mod * t))


def ruido(d, sem=0):
    return rng(sem).uniform(-1, 1, n_de(d))


def filtro(x, baixo=0.0, alto=22050.0, borda=.35):
    """Passa-faixa no domínio da frequência, com bordas suaves (em oitavas)."""
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR) + 1e-9
    g = np.ones(len(f))
    if baixo > 0:
        g *= 1 / (1 + (baixo / f) ** (2 / borda))
    if alto < SR / 2:
        g *= 1 / (1 + (f / alto) ** (2 / borda))
    return np.fft.irfft(X * g, n)


def cor(d, baixo, alto, sem=0, borda=.35):
    """Ruído já filtrado e com volume uniforme."""
    y = filtro(ruido(d, sem), baixo, alto, borda)
    return y / (np.sqrt(np.mean(y ** 2)) + 1e-9) * .3


def varre(x, faixa0, faixa1, passos=10, borda=.3):
    """Filtro que anda de faixa0=(baixo, alto) a faixa1 ao longo do som."""
    n = len(x); y = np.zeros(n)
    u = np.linspace(0, 1, n)
    for k in range(passos):
        c = k / (passos - 1)
        lo = faixa0[0] * (faixa1[0] / max(faixa0[0], 1)) ** c if faixa0[0] > 0 else 0
        hi = faixa0[1] * (faixa1[1] / faixa0[1]) ** c
        y += filtro(x, lo, hi, borda) * np.clip(1 - np.abs(u - c) * (passos - 1), 0, 1)
    return y


def modos(lista, d, sem=0, batida=None):
    """Corpo que ressoa: lista de (hz, volume, queda). Dá metal, madeira, vidro e sino."""
    t = tempo(d); y = np.zeros(len(t)); r = rng(sem)
    for hz, vol, queda in lista:
        if hz < SR * .45:
            y += np.sin(TAU * hz * t + r.uniform(0, TAU)) * vol * np.exp(-t * queda)
    y *= np.minimum(t / .0008, 1)
    return y


def estalos(d, por_s, baixo, alto, sem=0, queda=900.0, forca=(.2, 1.0)):
    """Impulsos soltos no tempo: brasa, pedrinhas, gelo rachando, faíscas."""
    n = n_de(d); r = rng(sem); y = np.zeros(n)
    q = r.poisson(por_s * d)
    cauda = np.exp(-np.arange(int(SR * .03)) / SR * queda)
    for _ in range(q):
        i = r.integers(0, n)
        k = min(len(cauda), n - i)
        y[i:i + k] += r.uniform(-1, 1, k) * cauda[:k] * r.uniform(*forca)
    return filtro(y, baixo, alto)


def dedilhada(hz, d, brilho=.5, sem=0, firme=.996):
    """Corda dedilhada (Karplus-Strong), vetorizada por blocos."""
    n = n_de(d); p = max(int(SR / hz), 2)
    r = rng(sem)
    buf = r.uniform(-1, 1, p)
    buf = filtro(np.tile(buf, 4), 0, 1500 + 9000 * brilho)[:p]
    y = np.empty(n); k = 0
    while k < n:
        m = min(p, n - k)
        y[k:k + m] = buf[:m]
        buf = firme * .5 * (buf + np.roll(buf, -1))
        k += m
    return y


# --- Efeitos ---

def atraso(x, s, vol=.4, volta=.35, vezes=4):
    k = int(s * SR); y = np.concatenate([x, np.zeros(k * vezes)])
    for i in range(1, vezes + 1):
        y[k * i:k * i + len(x)] += x * vol * volta ** (i - 1)
    return y


_ri = {}


def resposta(t60, brilho=.5, sem=1, estereo=False):
    ch = (sem, t60, brilho, estereo)
    if ch not in _ri:
        n = n_de(t60 * 1.2); t = np.arange(n) / SR
        def um(s):
            # filtra o ruído parado e só depois aplica a queda: o filtro é circular e traria o começo para o fim
            h = rng(s).normal(0, 1, n)
            claro = filtro(h, 200, 2000 + 10000 * brilho) * np.exp(-t * (6.9 + 3.0) / t60)   # os agudos morrem antes
            escuro = filtro(h, 80, 900) * np.exp(-t * 6.9 / t60)
            h = claro + escuro * .7
            h[:int(.004 * SR)] *= np.linspace(0, 1, int(.004 * SR))
            h[-int(.05 * SR):] *= np.linspace(1, 0, int(.05 * SR))
            return h / np.sqrt(np.sum(h ** 2))
        _ri[ch] = (um(sem), um(sem + 77)) if estereo else um(sem)
    return _ri[ch]


def convolve(x, h):
    n = len(x) + len(h) - 1; m = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:n]


def reverb(x, t60=.8, mix=.25, brilho=.5, pre=.008, sem=1):
    """Sala: devolve o som com a cauda (fica mais comprido)."""
    molhado = convolve(x, resposta(t60, brilho, sem))
    p = int(pre * SR)
    y = np.zeros(len(molhado) + p)
    y[:len(x)] += x
    y[p:] += molhado * mix * 2.2
    return y


def reverb_estereo(e, d, t60=1.8, mix=.25, brilho=.5, sem=3):
    he, hd = resposta(t60, brilho, sem, True)
    me, md = convolve(e, he), convolve(d, hd)
    n = len(me)
    oe, od = np.zeros(n), np.zeros(n)
    oe[:len(e)] += e; od[:len(d)] += d
    return oe + me * mix * 2.2 + md * mix * .5, od + md * mix * 2.2 + me * mix * .5


def satura(x, ganho=1.5):
    return np.tanh(x * ganho) / np.tanh(ganho)


def afina(x, fator):
    """Toca mais agudo (fator > 1) ou mais grave, mudando a duração junto."""
    n = int(len(x) / fator)
    return np.interp(np.arange(n) * fator, np.arange(len(x)), x)


def inverte(x):
    return x[::-1].copy()


def soma(*partes):
    """Soma camadas: cada parte é um vetor ou (vetor, atraso em s)."""
    itens = [(p, 0.0) if isinstance(p, np.ndarray) else p for p in partes]
    n = max(len(p) + int(a * SR) for p, a in itens)
    y = np.zeros(n)
    for p, a in itens:
        i = int(a * SR)
        y[i:i + len(p)] += p
    return y


def acaba(x, d=.02):
    k = min(n_de(d), len(x))
    x = x.copy(); x[-k:] *= np.linspace(1, 0, k) ** 2
    return x


def apara(x, limiar=.0015, cauda=.03):
    """Corta o silêncio do fim."""
    m = np.max(np.abs(x)) + 1e-9
    ix = np.nonzero(np.abs(x) > m * limiar)[0]
    fim = min(len(x), (ix[-1] if len(ix) else 0) + n_de(cauda))
    return acaba(x[:fim], cauda)


def nivela(x, pico=.89):
    return x / (np.max(np.abs(x)) + 1e-9) * pico


def volume_medio(x):
    """dB RMS dos 300 ms mais fortes, para igualar os sons entre si."""
    k = min(len(x), n_de(.3)); e = np.convolve(x ** 2, np.ones(k) / k, 'valid')
    return 10 * np.log10(np.max(e) + 1e-12)


# --- Arquivo ---

def gravar(caminho, x, d=None, q=5):
    """x mono, ou x e d para estéreo. Grava OGG Vorbis pelo ffmpeg."""
    canais = 1 if d is None else 2
    dados = x if d is None else np.stack([x, d], 1).ravel()
    pcm = (np.clip(dados, -1, 1) * 32767).astype('<i2')
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        w = wave.open(t + '/a.wav', 'wb'); w.setnchannels(canais); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', t + '/a.wav', '-c:a', 'libvorbis', '-q:a', str(q), caminho], check=True)


# --- Soma de camadas de tamanhos diferentes ---

class V(np.ndarray):
    """Vetor de som: somar dois de tamanhos diferentes alinha pelo começo e completa com silêncio."""
    __array_priority__ = 20

    def __add__(self, o):
        if isinstance(o, np.ndarray) and o.ndim == 1 and len(o) != len(self):
            y = np.zeros(max(len(o), len(self))).view(V)
            y[:len(self)] = self
            y[:len(o)] = np.add(y[:len(o)], o)
            return y
        return np.add(self, o).view(V)

    __radd__ = __add__


def _como_v(f):
    def g(*a, **k):
        y = f(*a, **k)
        return y.view(V) if isinstance(y, np.ndarray) and y.ndim == 1 else y
    g.__name__ = f.__name__; g.__doc__ = f.__doc__
    return g


for _n in ['decai', 'sino', 'adsr', 'rampa', 'rampa_exp', 'seno', 'serra', 'quadrada', 'fm', 'ruido', 'filtro', 'cor', 'varre', 'modos', 'estalos', 'dedilhada',
           'atraso', 'reverb', 'satura', 'afina', 'inverte', 'soma', 'acaba', 'apara', 'nivela', 'convolve']:
    globals()[_n] = _como_v(globals()[_n])
