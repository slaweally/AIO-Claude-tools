<div align="center">

# AIO-Claude-tools

**Claude Code'a tek komutla tam bir alet çantası: daha az kod, daha az token, kod grafiği, gerçek tarayıcı ve insan gibi yazılmış metin.**

[Ponytail](https://github.com/DietrichGebert/ponytail), [Graphify](https://github.com/Graphify-Labs/graphify), [Playwright CLI](https://github.com/microsoft/playwright), [TokenEconomizer](https://github.com/microsoft/TokenEconomizer), [Humanizer](https://github.com/blader/humanizer) ve [Headroom](https://github.com/headroomlabs-ai/headroom) araçlarını tek seferde kurar, ayarlar ve Claude'un ilk mesajdan itibaren bunları kullanmasını sağlayan kuralları yazar.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Windows, Linux, macOS](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)
![Claude Code](https://img.shields.io/badge/for-Claude%20Code-D97757)

[English](README.md) · **Türkçe**

</div>

---

## Kurulum

Claude Code ile kullanacağınız projenin klasöründe çalıştırın.

**Windows (PowerShell)**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.ps1))) -Yes
```

**Linux ve macOS**

```bash
curl -fsSL https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.sh | bash -s -- --yes
```

Sonra Claude Code'u o klasörde yeniden başlatın ve klasöre güvenin. Claude Code altı plugin'in kurulumunu önerir. Önermezse [İngilizce README](README.md#adding-the-plugins-by-hand) içindeki komutlarla elle ekleyin. Kod grafiğini üretmek için bir kez `/graphify .` çalıştırın ve işe başlayın. Bundan sonra Claude her oturuma bu araçları aklında tutarak başlar.

Çalıştırmadan önce okumak isterseniz repoyu klonlayıp `./install.sh` ya da `.\install.ps1` çalıştırın. Betikler kısadır ve `--dry-run` hiçbir şeyi değiştirmeden tüm adımları gösterir.

## Bu araçlar neden birlikte kullanılmalı

Yapay zekâ kod asistanları tahmin edilebilir şekillerde güç harcar: görevin gerektirdiğinden fazla kod yazarlar, her oturumda aynı dosyaları baştan okurlar, devasa logları bağlama doldururlar, yaptıkları sayfayı göremezler ve İngilizce metinleri yapay zekâ gibi okunur. Aşağıdaki her araç bunlardan birini çözer. Birlikte döngünün tamamını kapsarlar: kodu anla, daha azını yaz, gerçek tarayıcıda kontrol et, bağlamı küçük tut, temiz metin yaz.

| Araç | Ne yapar | Neden pakette |
|---|---|---|
| [**Ponytail**](https://github.com/DietrichGebert/ponytail) | Ajanı "en tembel kıdemli geliştirici" gibi düşündürür: var olanı kullan, standart kütüphaneyi kullan, çalışan en küçük şeyi yaz, doğrulama ve güvenliği asla kesme. `/ponytail-review`, `/ponytail-audit`, `/ponytail-debt` komutlarını ekler. | Yazılacak, gözden geçirilecek ve bakımı yapılacak daha az kod. Proje kendi testinde -%53 kod ve -%45 token bildiriyor. |
| [**Graphify**](https://github.com/Graphify-Labs/graphify) | Kod tabanını, dokümanları, SQL şemalarını ve konfigürasyonları sorgulanabilir bir bilgi grafiğine çevirir. Yerel AST ayrıştırma, vektör deposu yok. | Claude dosya dosya okumak yerine grafiğe sorar. |
| [**Playwright CLI**](https://github.com/microsoft/playwright) | Kodlama ajanları için tarayıcı otomasyonu. Skill'i sayesinde Claude çalışan uygulamanızı açar, tıklar ve sonucu görür. | Claude arayüz işini tahmin etmek yerine gerçekten doğrular. Playwright dokümanlarına göre CLI, MCP'den daha az token harcar. |
| [**TokenEconomizer**](https://github.com/microsoft/TokenEconomizer) | Deponun nasıl çalıştığını öğrenir (mikro-skill'ler), hiç kullanmadığınız araçları budar ve hata döngülerini kırar. | Proje, SWE-Bench görevlerinde beş ajan ve model kombinasyonunda ortalama %18,4 ile %30,9 arası daha düşük maliyet bildiriyor. |
| [**Humanizer**](https://github.com/blader/humanizer) | Yapay zekâ gibi görünen İngilizce metni insan yazmış gibi yeniden yazar. Koda ve linklere dokunmaz. | Sohbet botu gibi okunmayan README, doküman ve sürüm notları. |
| [**Headroom**](https://github.com/headroomlabs-ai/headroom) | Araç çıktılarını, logları, dosyaları ve JSON'u modele ulaşmadan sıkıştırır. | Uzun loglar bağlam penceresini yemez. Proje, kodlama ajanlarında yaklaşık %20, JSON'da %60 ile %95 arası daha az token bildiriyor. |

Rakamlar her projenin kendi README ve ölçümlerinden alınmıştır, bu repo tarafından ölçülmemiştir. Sizin sonuçlarınız farklı olabilir.

## Kurulum betiği ne yapar

1. **Temel gereksinimleri kontrol eder, önce sorar:** Node.js ve `uv`. Windows'ta `winget`, Linux ve macOS'ta paket yöneticiniz ya da resmi `uv` betiği kullanılır.
2. **Araçları makineye kurar:** `uv tool install graphifyy`, `uv tool install --python 3.13 "headroom-ai[all]"` ve `npm install -g @playwright/cli@latest`. Zaten kurulu olanı atlar.
3. **Playwright skill'ini projeye ekler** (`.claude/skills/playwright-cli`).
4. **Plugin'leri projenin `.claude/settings.json` dosyasına kaydeder.** Mevcut ayarlarınız birleştirilir, üzerine yazılmaz. `false` yaptığınız bir şey `false` kalır.
5. **`CLAUDE.md` dosyasına bir kural bloğu ekler.** Claude'a önce grafiği okumasını, kod yazmadan Ponytail merdivenini çıkmasını, işi bitirmeden gözden geçirmesini, arayüzü tarayıcıda doğrulamasını ve İngilizce metinde Humanizer çalıştırmasını söyler. Blok `AIO-CLAUDE-TOOLS` işaretleri arasındadır, tekrar çalıştırınca yerinde güncellenir, dosyanın geri kalanına dokunulmaz.
6. **Varsayılan olarak hepsini git dışında tutar** (`.git/info/exclude`). Yalnızca bu çalıştırmanın oluşturduğu dosyalar gizlenir. Zaten var olan dosyalar olduğu gibi kalır. Ekibin commit etmesini istiyorsanız `--share` kullanın.

Headroom proxy'sini asla açmaz ve Claude'u onun üzerinden yönlendirmez. Bu, makinenizdeki her oturumun API ile konuşma şeklini değiştirir, bu yüzden karar sizindir.

## Seçenekler

| Windows | Linux / macOS | Anlamı |
|---|---|---|
| `-Yes` | `--yes` | Kurmadan önce sormaz |
| `-DryRun` | `--dry-run` | Her adımı gösterir, hiçbir şeyi değiştirmez |
| `-Uninstall` | `--uninstall` | Proje kayıtlarını ve `CLAUDE.md` bloğunu kaldırır |
| `-Share` | `--share` | Yeni proje dosyalarını git'e görünür bırakır |
| `-Without a,b` | `--without a,b` | Araç atlar: `ponytail`, `graphify`, `tokeneconomizer`, `humanizer`, `headroom`, `playwright` |
| `-Dir YOL` | `--dir YOL` | Proje klasörü (varsayılan: bulunduğunuz klasör) |

## Kaldırma

```bash
./install.sh --uninstall        # ya da: .\install.ps1 -Uninstall
```

Plugin kayıtlarını, `CLAUDE.md` bloğunu ve git dışlamalarını kaldırır. Global araçlar ve Playwright skill klasörü yerinde kalır. Onları da kaldırmak için:

```bash
uv tool uninstall graphifyy
uv tool uninstall headroom-ai
npm uninstall -g @playwright/cli
```

## Güvenlik ve gizlilik

- Betik yalnızca `install.sh`, `install.ps1` ve `lib/apply.mjs` içinde okuyabileceğiniz komutları çalıştırır. Bu repo hiçbir yere veri göndermez.
- Araçlar resmi kaynaklardan (PyPI, npm, GitHub marketplace) iner. Linux ve macOS'ta `uv` yoksa resmi `uv` betiği de indirilir. `--yes` vermezseniz önce sorar.
- Ayrıştıramadığı bir `settings.json` dosyasına dokunmaz, durur ve sizi uyarır.
- TokenEconomizer kendi model çağrılarını ajanınız üzerinden yapar, bu çağrılar kullanım limitinizden düşer.

## Sık sorulanlar

**Bu ne işe yarar?** Claude Code'un daha az kod yazması, daha az token harcaması ve kendi işini kontrol etmesi için gereken araçları, altı projeyi elle kurup ayarlamadan kurar.

**Kaldırınca repoma ne olur?** `.claude/settings.json`, `CLAUDE.md` bloğu ve git dışlamaları geri alınır. `.gitignore` dosyanıza hiç dokunulmaz.

**Tekrar çalıştırabilir miyim?** Evet, istediğiniz kadar. Yalnızca eksik olanı değiştirir.

**Anthropic ya da araç sahipleriyle bağlantısı var mı?** Hayır. Bağımsız bir kurulum aracıdır. Her araç sahibine aittir ve kendi lisansını taşır.

## Teşekkür ve lisanslar

Bu repo yalnızca başkalarının işini kurar ve ayarlar. Onlara yıldız verip destek olun. Lisans tablosu için [İngilizce README](README.md#credits-and-licenses) sayfasına bakın. Kurulum aracının kendisi [MIT Lisansı](LICENSE) ile yayımlanır. Bakımcı: [Slaweally](https://github.com/Slaweally).
