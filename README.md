# 🎄 Yılbaşı Ağacı

macOS masaüstünün sol alt köşesinde duran, karlı, bordo kurdeleli ve ışıklı bir yılbaşı ağacı.

<p align="center">
  <img src="ornek.gif" alt="Ağaca tıklayınca ve sürükleyince kar dökülüyor" width="364">
</p>

<p align="center"><i>Işıklar yanıp sönüyor; ağaca tıklayınca ya da tıklayıp sürükleyince kar dökülüyor.</i></p>

Masaüstünde böyle görünüyor:

![Masaüstünde](masaustu.jpg)

Açık ve koyu arka planda:

![Önizleme](onizleme.png)

## Özellikler

- Karlı çam dalları, bordo kadife fiyonk ve uzun kurdele kuyrukları
- Parlak bordo süsler, yanıp sönen sıcak ışıklar ve hafif kar yağışı
- Altında 3B hediye kutuları ve çantalar
- Ağaca tıklayınca tıkladığınız yerden kar dökülür; tıklayıp sürükleyince kar da sürüklendiğiniz yöne savrulur
- Pencerelerin arkasında, masaüstü simgelerinin hizasında durur; Dock simgesi yoktur
- Animasyonlar Core Animation ile çalışır, işlemciyi neredeyse hiç kullanmaz
- Oturum açıldığında otomatik başlar

## Kurulum

Xcode Command Line Tools gerekir (`xcode-select --install`).

```bash
git clone https://github.com/servazengin/yilbasi-agaci.git
cd yilbasi-agaci
./kur.sh
```

## Kapatma ve kaldırma

- Geçici olarak kapatmak için ağaca sağ tıklayıp **Ağacı Kapat**'ı seçin. Bir sonraki oturum açılışında yeniden başlar.
- Tamamen kaldırmak için:

```bash
./kaldir.sh
```

## Ayarlar

`YilbasiAgaci.swift` dosyasındaki şu değerlerle oynayabilirsiniz:

- `S` (dosyanın başında): ağacın boyutu
- `centerFromLeft` (`AppDelegate` içinde): ağacın ortasının ekranın sol kenarına uzaklığı (Dock'a değiyorsa küçültün)

Değişiklikten sonra `./kur.sh` komutunu tekrar çalıştırın.
