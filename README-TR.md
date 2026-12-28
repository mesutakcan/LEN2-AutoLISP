[English](README.md) | Türkçe

# LEN2 AutoLISP

Açık 2B nesneleri tek adımda her iki uçtan uzatan veya kısaltan bir AutoCAD AutoLISP komutu.

## Özellikler

* Normal seçim yöntemleriyle aynı anda birçok nesne üzerinde çalışır
* Pozitif değer uzatır, negatif değer kısaltır
* Yay segmentleri ve eliptik yaylar kendi eğrisini izler
* Boşluğu kapanan yaylar çembere, eliptik yaylar tam elipse dönüşür
* Polyline kısaltılırken yetersiz kalan uç segmentler silinir ve kısaltma sıradaki segmentten sürer
* Son girilen mesafeyi oturum boyunca hatırlar
* Tek bir geri alma (undo) adımı olarak çalışır

## Desteklenen Nesneler

| Nesne | Notlar |
| --- | --- |
| `LINE` | İki uç noktasının Z değeri aynı olmalıdır |
| `ARC` | Uzatma boşluğu kapatırsa `CIRCLE` olur |
| `ELLIPSE` | Yalnızca eliptik yaylar. Uzatma boşluğu kapatırsa tam elips olur |
| `LWPOLYLINE` | Yay segmentleri dahil açık polyline nesneleri |
| `POLYLINE` | Eğri veya spline uydurulmamış açık 2B polyline nesneleri |

Spline, kapalı polyline, tam elips, 3B polyline, mesh ve kilitli katmanlardaki nesneler işlenmez.

## Kurulum

1. `LEN2.lsp` dosyasını indirin.
2. AutoCAD içinde `APPLOAD` komutunu çalıştırıp dosyayı seçin.
3. Her oturumda yüklenmesi için aynı penceredeki **Startup Suite** bölümüne ekleyin.

## Kullanım

1. `LEN2` yazın.
2. Mesafeyi girin veya köşeli ayraçlar içindeki değeri kabul etmek için Enter tuşuna basın. İlk değer 3'tür.
3. Nesneleri seçip Enter tuşuna basın.

Mesafe **her bir uca** uygulanır. `5` değeri toplam uzunluğu 10 artırır, `-5` değeri ise 10 azaltır.

Komut istemleri ve mesajlar İngilizcedir.

## Davranış Notları

**Yayların kapanması.** Mesafenin iki katı kalan boşluğa eşit veya ondan büyükse nesne kapanır, fazlası yok sayılır. Yayın yerine aynı özelliklere sahip yeni bir çember oluşturulduğu için handle değeri değişir.

**Polyline yay segmentleri.** Uzatma, uçtaki yay segmentini 360 dereceye veya üzerine çıkaracaksa polyline nesnesinin tamamı atlanır.

**Kısaltma.** İstenen değer için çok kısa olan nesne değiştirilmez. Polyline nesnelerinde uzunluk yol boyunca ölçülür ve silinen segmentlerin köşeleri de kaldırılır.

**2B polyline.** Kısaltma sırasında eski tip bir `POLYLINE` nesnesinden köşe silinirse nesne yeniden oluşturulur ve handle değeri değişir.

**Yeniden oluşturulan nesneler.** Yay çembere dönüştüğünde veya 2B polyline yeniden oluşturulduğunda, extension dictionary verisi ile eski nesneye bağlı ilişkili ölçü ve taramalar kaybolabilir.

**Değişken genişlik.** Kırpılan segmentlerde genişlikler yeniden hesaplanmaz. Ok ucu gibi sivrilen uçların şekli değişebilir veya uçlar kaybolabilir.

## Gereksinimler

AutoLISP desteği olan AutoCAD 2015 veya üzeri.

## Yazar

Mesut Akcan

* Blog: [mesutakcan.blogspot.com](https://mesutakcan.blogspot.com)
* GitHub: [github.com/mesutakcan](https://github.com/mesutakcan)
* Youtube: [youtube.com/mesutakcan](https://youtube.com/mesutakcan)
