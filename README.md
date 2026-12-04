# video-toolkit — أدوات الفيديو والمونتاج

مجموعة أوامر جاهزة للفيديو: قص، دمج، ضغط، تحويل، ترجمة عربية، صوت، لوجو، غلاف،
ومقدمة متحركة بـ Remotion. كل أمر بيتكلم لوحده، وبيقولك إيه اللي ناقص بدل ما يطلع
ملف بايظ.

A set of ready-to-use video commands: cut, join, compress, convert, burn Arabic
subtitles, audio work, logo, thumbnail, and an animated intro/outro with Remotion.
Every script explains itself with `--help` and fails loudly instead of writing a
broken file.

---

## ١. التثبيت / Install

```bash
git clone https://github.com/Beshoyadel1/video-toolkit.git
cd video-toolkit
chmod +x setup.sh scripts/*.sh demo/*.sh   # الملفات اللي جاية من جيت هاب مش executable
./setup.sh                 # يثبت كل حاجة: ffmpeg، Node، خطوط عربية، Remotion
./setup.sh --with-captions # + الترجمة التلقائية من الكلام (بينزّل موديل مرة واحدة)
./setup.sh --check         # يتأكد إن كل حاجة موجودة، من غير ما يثبت حاجة
```

الـ setup بيتأكد بعد التثبيت إن الأدوات شغالة فعلاً: بيعمل مقطع تجربة، ويقصه،
ويحرق عليه نص عربي.

---

## ٢. الأدوات — كل أداة، بتعمل إيه، وإمتى تستخدمها

| الأداة | بتعمل إيه | تستخدمها إمتى |
|---|---|---|
| `scripts/info.sh` | تقولك الملف مدته كام، مقاسه، صيغته، والجودة | قبل أي شغل، عشان تعرف إنت بتشتغل على إيه |
| `scripts/trim.sh` | تقص حتة من الفيديو (من ثانية لمدة معينة) | عايز تشيل أول الفيديو أو آخره أو جزء في النص |
| `scripts/concat.sh` | تلزق أكتر من فيديو في فيديو واحد | تجمع فصول أو مقاطع في ملف واحد |
| `scripts/compress.sh` | تصغّر حجم الفيديو | الفيديو تقيل ومش بيرفع على واتساب أو جوجل درايف |
| `scripts/convert.sh` | تغيّر الصيغة: mp4 / webm / gif / mp3 | محتاج صيغة معينة لموقع أو لجهاز |
| `scripts/gif.sh` | تعمل صورة متحركة GIF من جزء من الفيديو | تعليق متحرك أو شرح سريع في رسالة |
| `scripts/subtitles.sh` | تحرق ترجمة أو نص عربي جوه الصورة | الترجمة تبقى جزء من الفيديو، مش ملف جنبه |
| `scripts/caption.sh` | تكتب الترجمة لوحدها من الكلام | معندكش ترجمة جاهزة وعايز واحدة بسرعة |
| `scripts/audio.sh` | تستخرج الصوت، تشيله، تبدّله، أو تحط موسيقى تحته | تنضيف الصوت أو تحط موسيقى هادية |
| `scripts/speed.sh` | تسرّع أو تبطّأ الفيديو مع الصوت | شرح طويل عايز تقصّره |
| `scripts/resize.sh` | تظبط المقاس للموبايل أو مربع أو ديسكتوب | الفيديو أفقي وعايزه ينزل ريلز أو ستوري |
| `scripts/watermark.sh` | تحط لوجو على الفيديو | تعلّم فيديوهاتك باسمك أو لوجو الكنيسة |
| `scripts/thumbnail.sh` | تطلع صورة غلاف من لحظة معينة | محتاج صورة للفيديو على يوتيوب أو واتساب |

كل أداة ليها `--help` بيشرح الخيارات بمثال:

```bash
./scripts/trim.sh --help
```

---

## ٣. أمثلة سريعة / Quick examples

```bash
# تشوف الملف قبل أي حاجة
./scripts/info.sh clip.mp4

# تقص من الدقيقة 1 خُد 15 ثانية
./scripts/trim.sh -i clip.mp4 -o part.mp4 -s 60 -t 15

# تلزق مقاطع مختلفة المقاس
./scripts/concat.sh -o final.mp4 intro.mp4 body.mp4

# تصغّر الحجم للواتساب
./scripts/compress.sh -i clip.mp4 -o small.mp4 -q 28 --height 720

# تحوّل لويب أو GIF
./scripts/convert.sh -i clip.mp4 -o clip.webm
./scripts/gif.sh -i clip.mp4 -o clip.gif -s 3 -t 4 --width 480

# ترجمة عربية محروقة
./scripts/subtitles.sh -i lesson.mp4 -o lesson-sub.mp4 -s lesson.srt --size 46
./scripts/subtitles.sh -i clip.mp4 -o clip-text.mp4 --text "عيد ميلاد سعيد" --position center --size 72

# ترجمة تلقائية من الكلام
./scripts/caption.sh -i talk.mp4 -o talk.srt --language ar

# الصوت
./scripts/audio.sh extract -i clip.mp4 -o voice.mp3
./scripts/audio.sh mix -i talk.mp4 --audio music.mp3 -o final.mp4 --duck

# سرعة ومقاس ولوجو وغلاف
./scripts/speed.sh -i clip.mp4 -o fast.mp4 --speed 1.5
./scripts/resize.sh -i clip.mp4 -o phone.mp4 --preset phone --mode fill
./scripts/watermark.sh -i clip.mp4 -o logo.mp4 --logo logo.png --position tr --width 0.12
./scripts/thumbnail.sh -i clip.mp4 -o cover.jpg --time 12 --width 1280
```

---

## ٤. العربي والخطوط

- النص العربي بيتحرق بمحرك libass (نفس محرك مشغلات الفيديو)، فالحروف بتتصل
  والاتجاه من اليمين للشمال صح. مش overlay بسيط.
- الخط الافتراضي: **Noto Naskh Arabic**، و`./setup.sh` بيثبته. تقدر تغيّره:
  `--font "Cairo"` أو أي خط متثبت عندك، أو `--fonts-dir ./fonts` لخط في فولدر.
- لو حابب خط تاني، ثبّته على الجهاز (أو حطه في فولدر ومرّره بـ `--fonts-dir`).

---

## ٥. المقدمة المتحركة / Remotion

```bash
cd remotion
npm install
npm run studio        # معاينة في المتصفح
npm run render:intro  # remotion/out/intro.mp4
npm run render:outro  # remotion/out/outro.mp4
```

الكلام والمدد في `src/Root.tsx`.

---

## ٦. الاختبار / Testing

```bash
./demo/make-sample.sh   # يعمل مقاطع تجربة (أفقي، عمودي، من غير صوت) + ترجمة + لوجو
./demo/run-all.sh       # يشغّل كل أداة على المقاطع ويتأكد من الناتج بـ ffprobe
./demo/record-demo.sh   # يسجّل فيديو شرح للأدوات (محتاج Xvfb و scrot و xfce4-terminal)
```

`run-all.sh` بيطبع PASS/FAIL لكل أداة، وبيتأكد كمان إن الأداة بترفض المدخلات
الغلط بدل ما تطلع ملف ناقص. آخر مرة اتشغّل: **37 نجحوا، 0 فشلوا**.

---

## ٧. حاجات لازم تعرفها

- `trim.sh` بيعيد ترميز عشان القص يبقى بالملي. لو عايز سرعة من غير إعادة ترميز
  استخدم `--copy`، بس ساعتها القص بيقف على أقرب keyframe (بيحذّرك لو الفرق كبير).
- `concat.sh` بيوحّد المقاس والـ fps والصوت قبل الدمج، فالمقاطع المختلفة بتتدمج
  صح، بس بيتأخذ وقت أطول شوية.
- `compress.sh` بيقولك الملف صغر قد إيه؛ لو الناتج مش أصغر، بيحذّرك تجرب `-q` أعلى.
- الترجمة التلقائية (`caption.sh`) بتشتغل على الجهاز نفسه، مفيش حاجة بتترفع على
  النت. أول مرة بتنزّل الموديل (~500 ميجا لموديل small).
- الفيديوهات التجريبية بتتولد في `demo/sample` و`demo/out` و`demo/video`، ومش
  محتاج تحتفظ بيها.

---

## English

Same tools, same commands. `./setup.sh` installs ffmpeg, Node 18+, Arabic fonts
(Noto Naskh Arabic, Cairo) and the Remotion packages, then runs a smoke test.

Scripts: `info`, `trim`, `concat`, `compress`, `convert`, `gif`, `subtitles`,
`caption`, `audio` (extract / remove / replace / mix / volume), `speed`, `resize`,
`watermark`, `thumbnail`. Every one takes `-i` and `-o`, prints a short `--help`,
and exits non-zero with a clear message instead of writing a broken file.

Arabic and other right-to-left languages are rendered through libass, so letters
join and the direction is correct. The default font is Noto Naskh Arabic; change it
with `--font` or point at your own files with `--fonts-dir`.

`caption.sh` writes subtitles from speech with faster-whisper, fully offline
(`./setup.sh --with-captions`).

`remotion/` holds a starter for animated intro/outro cards: `npm run studio` to
preview, `npm run render:intro` to export.

Tests: `./demo/make-sample.sh && ./demo/run-all.sh` runs every script on real
clips and checks each output with ffprobe, including the failure paths.
