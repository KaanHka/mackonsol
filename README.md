# Mackonsol

**Mackonsol**, Claude Code için özelleştirilmiş, kendi sunucunuzda çalışan web arayüzü
[Webkonsol](https://github.com/KaanHka/webkonsol)'un **macOS yardımcı uygulamasıdır**. Mac'inizi Webkonsol
sunucusuna bir "cihaz" olarak bağlar: sunucudaki bir sohbeti bu cihaza yönlendirdiğinizde `claude` komutu
sunucuda değil **bu Mac'te** çalışır, çıktısı canlı olarak sunucudaki sohbete akar.

| Aile | Ne |
|---|---|
| [Webkonsol](https://github.com/KaanHka/webkonsol) | Sunucu + web arayüzü (Claude Code için) |
| [Mackonsol](https://github.com/KaanHka/mackonsol) | macOS uygulaması (bu depo) |
| [Winkonsol](https://github.com/KaanHka/winkonsol) | Windows uygulaması |

> Bu proje Anthropic'in resmî bir ürünü değildir; Anthropic ile bağlantısı yoktur. "Claude" ve "Claude Code"
> Anthropic'in markalarıdır. Uygulama yalnızca bilgisayarınızda kurulu Claude Code CLI'ını çalıştırır.

## Ne yapar

- **Webkonsol penceresi.** Uygulama penceresi, eşleştiğiniz Webkonsol sunucusunun arayüzünü açar.
- **Yerel Claude Code.** Cihaza bağlı sohbetlerde sunucu iş gönderir; uygulama bu Mac'teki `claude`'u başlatır,
  girdiyi iletir, stdout/stderr'i sunucuya geri akıtır, durdurma isteğinde süreci alt süreçleriyle sonlandırır.
- **Dosya senkronu.** Sunucunun paylaştığı dosyalar `~/Webkonsol/sunucu/` altına iner; burada değişen dosyalar
  sunucuya geri yüklenir.
- **`pano` köprüsü.** `~/Webkonsol/bin/pano` komutu, Webkonsol sunucusundaki Pano'ya gider; bu Mac'te çalışan
  Claude Code da `pano` komutunu sunucudaymış gibi kullanabilir.
- **Önizleme ve indirmeler.** Sunucunun kendi adresindeki bağlantılar (ör. sohbetteki bir PDF) uygulama içinde,
  aynı oturumla ayrı bir pencerede açılır; başka adresler varsayılan tarayıcıda açılır. İndirilen dosyalar
  İndirilenler klasörüne iner ve Finder'da seçili olarak gösterilir.

## Nasıl çalışır

### Sunucu adresi

Uygulama ilk açılışta Webkonsol sunucunuzun adresini sorar (tarayıcıda Webkonsol'u açtığınız adres, alt yol
dahil; ör. `https://sunucu.ornek/webkonsol`). Adres kaydedilince uygulama yeniden başlar. Adres şu sırayla
belirlenir:

1. Çalışma anındaki `WEBKONSOL_SUNUCU` ortam değişkeni,
2. uygulamada kaydedilen adres (yapılandırma dizinindeki `sunucu.txt`),
3. derlemede gömülen varsayılan adres (`WEBKONSOL_SUNUCU` ile derleme ya da depo kökünde `sunucu.txt`;
   bkz. `sunucu.txt.ornek`).

Adresi sonradan değiştirmek ya da silmek için:

```bash
~/Applications/Mackonsol.app/Contents/MacOS/mackonsol sunucu                         # geçerli adres
~/Applications/Mackonsol.app/Contents/MacOS/mackonsol sunucu https://yeni.ornek/yol  # değiştir
~/Applications/Mackonsol.app/Contents/MacOS/mackonsol sunucu --sil                   # kayıtlı adresi sil
```

Adres değişince eski sunucuya ait eşleşme ve senkron durumu silinir, `~/Webkonsol/sunucu` dizini
`~/Webkonsol/sunucu.eski-<zaman>` adıyla kenara alınır (eski sunucunun dosyaları yenisine yüklenmez).

### Eşleşme

1. Uygulama sunucuda bir eşleşme isteği açar (bilgisayar adı ve işletim sistemiyle).
2. Sunucu 8 karakterlik bir kod (`XXXX-XXXX`) üretir; uygulama penceresinde Webkonsol'un onay sayfası açılır.
3. Webkonsol yöneticisi kendi oturumuyla giriş yapıp kodu onaylar.
4. Uygulama onayı bekler (kod sunucunun belirlediği süre boyunca, varsayılan 10 dakika geçerlidir) ve onaylanınca
   cihaz belirtecini **bir kez** alır. Belirteç yapılandırma dizinindeki `cihaz.json`'a yalnız sahibine açık
   (0600) yazılır.
5. Cihaz Webkonsol ayarlarından silinirse sunucu belirteci reddeder; uygulama belirteci siler ve yeniden eşleşme
   ister.

Uygulama yalnız dışa bağlantı kurar; Mac'te dinleyen bir port açılmaz.

### İş kuyruğu (uzun yoklama)

Eşleşmiş uygulama sunucuya sürekli bir uzun yoklama isteği gönderir; sunucu bekleyen işleri (başlat, girdi,
girdiyi kapat, sonlandır, senkronla) bu isteğin yanıtında verir. Bağlantı koparsa uygulama artan aralıklarla
(en çok 30 sn) yeniden dener. Çıktı satırları en çok 150 ms ya da 200 satırda bir toplu gönderilir; ağ geçici
olarak giderse çıktı birikir ve sırası bozulmadan yeniden gönderilir.

Çalışma dizini sunucudan gelir: `~` ve `~/...` ev dizinine açılır; bu Mac'te var olmayan bir dizin istenirse
ev dizini kullanılır.

### Yerel `claude`'un bulunması

Finder'dan açılan uygulamaların `PATH`'i kısadır. Mackonsol bu yüzden:

- `PATH`'i giriş kabuğunuzdan okur (`$SHELL -ilc`, olmazsa `-lc`; `.zshrc`'deki nvm/fnm ayarları dahil),
- bilinen kurulum yerlerine bakar: `~/.local/bin`, `~/.claude/local`, nvm (en yeni Node sürümü önce), Volta,
  Bun, `~/.npm-global/bin`, asdf, mise, pnpm, Yarn, Homebrew (`/opt/homebrew/bin`), `/usr/local/bin`,
- bulamazsa kabuğa `command -v claude` diye sorar (ör. `alias claude=~/.claude/local/claude` takma adı).

`claude` iş başlatılırken bulunamazsa sohbete açıklayıcı bir hata yazılır; Claude Code sonradan kurulursa
uygulamayı yeniden başlatmak gerekmez.

### Dosya senkronu

- Hangi dosyaların eşitleneceğine **sunucu** karar verir: `senk/liste` yanıtındaki `kokler` (ayna dizinine göre
  göreli kök adları) ve `gizli` (dosyaları yalnız sahibine açık yazılacak kökler) alanları. Bu alanları
  göndermeyen eski sunucularda yalnız `.claude/CLAUDE.md` eşitlenir.
- Ayna: `~/Webkonsol/sunucu/<kök>/...`. Açılışta, sunucu istediğinde ve 30 sn'de bir iki yönlü eşitlenir.
- Her dosya için son eşitlenen sunucu özeti (SHA-256) tutulur. Yalnız bir taraf değiştiyse o taraf kazanır;
  **ikisi de değiştiyse sunucu kazanır**, yerel hâl yanına `<ad>.cakisma-<cihaz>` olarak kopyalanır.
- Yerelde silinen dosya bir sonraki turda yeniden iner; sunucudan kalkan ve yerelde değişmemiş dosya yerelden
  silinir.
- 5 MB'tan büyük dosyalar, sembolik bağlar ve çakışma kopyaları eşitlenmez. Sunucudan gelen yollar
  denetlenir: bildirilen köklerin dışı, `..`, mutlak yol, ters bölü ve `:` içeren yollar reddedilir.
- `~/.claude/CLAUDE.md` dosyanıza `<!-- webkonsol:baslangic -->` / `<!-- webkonsol:bitis -->` işaretleri
  arasında kısa bir blok eklenir: Claude Code'a bu cihazın bir Webkonsol sunucusuna bağlı olduğunu ve sunucu
  yolları yerine `~/Webkonsol/sunucu` altındaki kopyaları kullanması gerektiğini söyler. Dosyanın geri kalanına
  dokunulmaz.

### macOS davranışı

- Standart uygulama menüsü vardır (Düzenle menüsüyle kopyala/yapıştır kısayolları çalışır).
- Pencereyi kapatmak uygulamayı **kapatmaz**: pencere gizlenir, ajan arka planda çalışmaya devam eder; Dock
  simgesine tıklayınca pencere geri gelir.
- Uygulamadan tamamen çıkmak (⌘Q) bu Mac'teki sohbetleri durdurur.
- Penceresiz çalışma için `mackonsol ajan` alt komutu vardır (önceden eşleşmiş olmak gerekir).

## Gereksinimler

- macOS 11 veya üstü
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI kurulu ve **giriş yapılmış** olmalı
  (Terminal'de bir kez `claude` çalıştırıp oturum açın)
- Cihaz desteği olan bir [Webkonsol](https://github.com/KaanHka/webkonsol) sunucusu
- Derlemek için: Xcode komut satırı araçları (`xcode-select --install`) ve [Rust](https://rustup.rs)

## Kurulum (kaynaktan derleme)

```bash
git clone https://github.com/KaanHka/mackonsol.git
cd mackonsol
bash mac-derle.sh
```

Betik `cargo build --release` ile derler, `~/Applications/Mackonsol.app` paketini oluşturur, ad-hoc imzalar ve
açar. İlk derleme birkaç dakika sürer. Sunucu adresini gömmek isterseniz:

```bash
WEBKONSOL_SUNUCU=https://sunucu.ornek/webkonsol bash mac-derle.sh
```

Başka bir Mac'e kaynak götürmek için `./paketle.sh` kaynakları `target/mackonsol-kaynak.zip` dosyasına koyar
(`WEBKONSOL_SUNUCU` verilirse adres zip'e `sunucu.txt` olarak eklenir). Zip açılıp `bash mac-derle.sh`
çalıştırılır.

### İmzasız uygulama uyarısı (Gatekeeper)

Uygulama bir Apple geliştirici kimliğiyle imzalanmaz ve noter onayından geçmez. Kendi Mac'inizde derlediğinizde
genellikle uyarı çıkmaz. Başka bir yerden indirilmiş/kopyalanmış bir `Mackonsol.app` açılmazsa:

- Finder'da uygulamaya sağ tıklayıp **Aç**'ı seçin, ya da
- **Sistem Ayarları → Gizlilik ve Güvenlik** altında Mackonsol için **Yine de Aç**'a tıklayın.

## Güvenlik notları

- **Eşleştirdiğiniz sunucu, bu Mac'te sizin kullanıcı yetkilerinizle `claude` çalıştırabilir** (çalışma dizini,
  argümanlar ve ortam değişkenleri sunucudan gelir). Yalnız kendi yönettiğiniz ve güvendiğiniz bir Webkonsol
  sunucusuyla eşleştirin.
- Sunucuda cihaz belirtecinin yalnız SHA-256 özeti saklanır; belirtecin kendisi yalnız bu Mac'te, 0600 izinli
  dosyada durur. Cihazı Webkonsol ayarlarından silmek belirteci hemen geçersiz kılar.
- Uygulamanın kendisinin yazdığı yerler: yapılandırma dizini
  (`~/Library/Application Support/io.github.kaanhka.mackonsol/`: `sunucu.txt`, `cihaz.json`,
  `senk-durum.json`), `~/Webkonsol/` (`sunucu/` aynası ve `bin/pano`) ve `~/.claude/CLAUDE.md` içindeki
  yönetilen blok. Senkron yalnız sunucunun bildirdiği kökler içinde, `~/Webkonsol/sunucu` altında yazar.
- Sunucu adresi formu yalnız uygulamanın kendi yerel sayfasından kabul edilir; sunucudaki ya da sohbetteki bir
  bağlantı adresi değiştiremez.

## Kaldırma

1. Uygulamadan çıkın (⌘Q).
2. `~/Applications/Mackonsol.app` paketini silin.
3. İsterseniz verileri de silin: `~/Library/Application Support/io.github.kaanhka.mackonsol/` ve `~/Webkonsol/`.
4. `~/.claude/CLAUDE.md` içindeki `webkonsol:baslangic` … `webkonsol:bitis` bloğunu silin.
5. Webkonsol ayarlarından cihazı silin.

## Geliştirme

Rust kodu Linux'ta da derlenip sınanabilir (WebKitGTK geliştirme paketleri gerekir):

```bash
cargo build
cargo test
cargo clippy --all-targets
```

Kod yapısı: `src/main.rs` (pencere, eşleşme, senkron döngüsü), `src/ajan.rs` (iş kuyruğu, `claude`
süreçleri), `src/senk.rs` (senkron planı), `src/yol.rs` (PATH ve `claude` bulma), `src/ayar.rs` (adres,
belirteç, dizinler), `src/claudemd.rs`, `src/pano.rs`, `src/api.rs`. Ürün adı ve identifier
`tauri.conf.json`'dan okunur.

## Lisans

[MIT](LICENSE)

---

## English summary

**Mackonsol** is the macOS companion app for [Webkonsol](https://github.com/KaanHka/webkonsol), a self-hosted web
interface customized for Claude Code. It pairs your Mac with a Webkonsol server as a "device": chats routed to
the device run the locally installed `claude` CLI on your Mac and stream output back to the server. Sibling
projects: [Webkonsol](https://github.com/KaanHka/webkonsol) (server + web UI) and
[Winkonsol](https://github.com/KaanHka/winkonsol) (Windows).

- **Pairing:** the app requests an 8-character code; a Webkonsol administrator approves it; the app receives a
  device token once (stored 0600 locally; the server keeps only its SHA-256 hash). Outbound connections only.
- **Job queue:** long polling; the app starts/stops local `claude` processes, forwards input and streams output.
  `claude` is located via your login shell's `PATH`, common install locations (nvm, Volta, Bun, asdf, mise,
  pnpm, Homebrew…) and shell aliases.
- **File sync:** the server decides which roots to share (`kokler` / `gizli` fields of `senk/liste`; older
  servers: only `.claude/CLAUDE.md`). Mirror at `~/Webkonsol/sunucu`, two-way every 30 s; on conflict the server
  wins and the local copy is kept as `<name>.cakisma-<device>`. A small managed block is added to
  `~/.claude/CLAUDE.md`.
- **`pano` bridge:** `~/Webkonsol/bin/pano` talks to the server's board.
- **macOS:** closing the window hides it (the agent keeps running); click the Dock icon to bring it back; ⌘Q quits.
- **Server address:** asked on first launch, or embedded at build time with `WEBKONSOL_SUNUCU`; change it later
  with `mackonsol sunucu <url>`.
- **Build:** `bash mac-derle.sh` (Xcode CLT + Rust) → `~/Applications/Mackonsol.app` (ad-hoc signed; if
  Gatekeeper blocks a copied app, right-click → Open or "Open Anyway" in Privacy & Security).
- **Security:** a paired server can run `claude` on your Mac with your user privileges — pair only with a server
  you control.
- **Requirements:** macOS 11+, Claude Code CLI installed and signed in.

Not an official Anthropic product; not affiliated with Anthropic. MIT licensed.
