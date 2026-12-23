# OmaClick

[English](README.md) · فارسی

**منوی راست‌کلیک دسکتاپ، به سبک ویندوز، برای دسکتاپ Omarchy.**

در بیشتر دسکتاپ‌های لینوکس، راست‌کلیک روی دسکتاپ خالی هیچ کاری نمی‌کند. OmaClick
یک منوی واقعی همان‌جا می‌سازد — ترمینال، فایل‌ها، ظاهر، ضبط تصویر، سیستم و ویرایش
منو — با زیرمنوهای تودرتو، و آن را با استایل منوی خود Omarchy می‌کشد.

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Lint](https://github.com/shayanshahravi/OmaClick/actions/workflows/lint.yml/badge.svg)](https://github.com/shayanshahravi/OmaClick/actions/workflows/lint.yml)
[![Omarchy compatible](https://img.shields.io/badge/Omarchy-Quattro-1f6feb.svg)](https://omarchy.org)
[![Release](https://img.shields.io/github/v/release/shayanshahravi/OmaClick?color=green)](https://github.com/shayanshahravi/OmaClick/releases)

![منوی راست‌کلیک OmaClick روی دسکتاپ خالی](preview.png)

## ویژگی‌ها

- **راست‌کلیک روی هر جای دسکتاپ** منو را دقیقاً زیر نشانگر ماوس باز می‌کند.
- **زیرمنوهای تودرتو**: با هاور روی ردیف والد (تأخیر ۱۲۰ میلی‌ثانیه)، کلیک، یا
  کلید جهت‌دار باز می‌شوند. وقتی ماوس از روی شکاف به سمت زیرمنو می‌رود باز می‌ماند و
  ۲۲۰ میلی‌ثانیه پس از ترک ردیف والد و زیرمنو بسته می‌شود؛ هاور روی ردیف ساده
  زیرمنوی قبلی را پس از ۱۵۰ میلی‌ثانیه می‌بندد. اگر سمت ترجیحی جا نداشته باشد،
  زیرمنو به سمت مقابل کارت والد می‌رود و هرگز از لبه‌ی صفحه یا ارتفاع نوار بالا
  بیرون نمی‌زند.
- **کارت‌های اسکرول‌شو**: هر کارت یک `Flickable` با سقف ارتفاع صفحه است، پس منوی
  بلند یا فونت درشت (`omarchy display text size`) بریده نمی‌شود.
- **کاملاً با کیبورد**: `Up`/`Down` (با رد شدن از جداکننده‌ها)، `Home`/`End`،
  `Enter`، `Left`/`Right` برای ورود و خروج از زیرمنو، و `Esc` برای بستن یک سطح یا
  کل منو. هاور ماوس و کیبورد یک انتخاب مشترک دارند.
- **ظاهر بومی Omarchy**: پالت `Color.menu.*` روی `BorderSurface`، گردی گوشه و
  حاشیه‌ی تم فعال، محو شدن باز شدن در ۱۰۰ میلی‌ثانیه، و نوشته‌ها با
  `Style.menuFontFamily` و `Style.fontBaseSize` (هم‌راه با `omarchy font set`،
  `OMARCHY_MENU_FONT` و اندازه‌ی متن).
- **کانفیگ زنده‌ی کاربر**: فایل `~/.config/omarchy/extensions/omaclick.json` زیر
  نظر است؛ با ذخیره‌ی آن منو فوراً به‌روز می‌شود. این فایل بیرون از پوشه‌ی پلاگین
  است، پس `omarchy plugin update` هرگز به آن دست نمی‌زند. اگر فایل نبود یا JSON خراب
  بود، بدون کرش به پیش‌فرض‌های توکار برمی‌گردد.
- **`ویرایش منو…`**: اگر کانفیگ کاربر نبود، از روی `config/omaclick.example.json`
  می‌سازدش و با `$VISUAL`، `$EDITOR`، لانچر ادیتور Omarchy یا `xdg-open` بازش
  می‌کند.
- **ترجمه‌های همراه**: `i18n/en.json`، `fa.json` و `fr.json` با لودر مستقل.
  فارسی چیدمان راست‌به‌چپ، جهت پیکان زیرمنو و کلیدهای چپ/راست را برعکس می‌کند.
- **ژست‌های دسکتاپ**: دابل‌کلیک چپ هنوز والپیپر را عوض می‌کند؛ دابل‌راست‌کلیک برای
  تم با `gestures.enableDoubleRightClick` فعال می‌شود (پیش‌فرض خاموش است تا اولین
  راست‌کلیک فوراً منو را باز کند).
- **پشتیبانی از چند مانیتور**: هر صفحه سطح خودش را دارد و منو روی همان صفحه‌ای باز
  می‌شود که کلیک کرده‌اید.

منوی پیش‌فرض:

| آیتم              | کاری که انجام می‌دهد                                            |
| ----------------- | --------------------------------------------------------------- |
| Terminal          | `omarchy-launch-terminal`                                       |
| Files             | `omarchy-launch-nautilus`                                       |
| Appearance ▸      | والپیپر بعدی · انتخاب تم · انتخاب فونت                           |
| Capture ▸         | اسکرین‌شات ناحیه · اسکرین‌شات تمام‌صفحه · انتخاب رنگ              |
| System ▸          | تنظیمات · بارگذاری مجدد شل · قفل صفحه · منوی خاموشی              |
| Edit Menu…        | ساخت/باز کردن `~/.config/omarchy/extensions/omaclick.json`      |

اکشن‌های زیرمنو از ابزارهای خود Omarchy استفاده می‌کنند:
`omarchy-theme-bg-switcher` + `omarchy-theme-bg-set`،
`omarchy-theme-switcher` + `omarchy-theme-set`، `omarchy-menu summon style.font`،
`omarchy-capture-screenshot region|fullscreen`، `hyprpicker -a`،
`omarchy-menu summon setup`، `omarchy-restart-shell`، `omarchy-system-lock` و
`omarchy-menu summon system`.

## پیش‌نیازها

- **Omarchy** (شل Quattro، مانیفست پلاگین با `schemaVersion: 1`).
- هیچ پکیج اضافه، هیچ سرویس پس‌زمینه و هیچ کلید ترکیبی Hyprland لازم نیست.

## نصب

با مدیر پلاگین Omarchy:

```sh
omarchy plugin add https://github.com/shayanshahravi/OmaClick.git --enable
```

یا از داخل مخزن با اسکریپت نصب، که نسخه‌ی دستیِ قبلی منو را هم بازنشسته می‌کند:

```sh
git clone https://github.com/shayanshahravi/OmaClick.git
cd OmaClick
./install.sh
```

در هر دو حالت پلاگین در مسیر
`~/.config/omarchy/plugins/io.github.shayanshahravi.omaclick/` نصب و بلافاصله
فعال می‌شود. نیازی به ری‌استارت شل نیست؛ روی دسکتاپ راست‌کلیک کنید.

## استفاده

- **راست‌کلیک روی دسکتاپ** → منو زیر نشانگر باز می‌شود.
- **هاور روی ردیفی با ▸** → زیرمنو پس از ۱۲۰ میلی‌ثانیه باز می‌شود.
- **کلیک روی ردیف** → دستورش را اجرا می‌کند یا زیرمنو را باز می‌کند.
- **`Esc`** → زیرمنو و سپس کل منو را می‌بندد.
- **`Up` / `Down` / `Home` / `End` / `Enter`** → ناوبری با کیبورد.
- **`Right` / `Left`** → ورود و خروج از زیرمنو (در فارسی برعکس).
- **دابل‌کلیک روی والپیپر** → والپیپر بعدی.

## شخصی‌سازی

از دکمه‌ی **ویرایش منو…** در منو استفاده کنید، یا فایل
`~/.config/omarchy/extensions/omaclick.json` را دستی ویرایش کنید. نمونه‌ی کامل در
[`config/omaclick.example.json`](config/omaclick.example.json) است؛ فایل زیر نظر
است و با ذخیره شدن، منو بدون ری‌استارت شل به‌روز می‌شود.

کلیدهای پشتیبانی‌شده:

```json
{
  "language": "auto",
  "gestures": {
    "doubleLeftClickCommand": "omarchy-theme-bg-next",
    "enableDoubleRightClick": false,
    "doubleRightClickCommand": "omarchy-theme-next"
  },
  "entries": [
    { "key": "menu.terminal", "label": "ترمینال", "icon": "", "command": "omarchy-launch-terminal" },
    { "separator": true },
    {
      "key": "menu.system",
      "label": "سیستم",
      "children": [
        { "label": "اسکریپت من", "command": "~/bin/my-script" }
      ]
    }
  ]
}
```

- `language`: `"auto"` (از زبان سیستم)، `"en"`، `"fa"` یا `"fr"`.
- `gestures.doubleLeftClickCommand`: دستور دابل‌کلیک چپ روی دسکتاپ؛ پیش‌فرض
  سوییچر والپیپر است.
- `gestures.enableDoubleRightClick`: پیش‌فرض `false`. اگر `true` شود، اولین
  راست‌کلیک ۴۰۰ میلی‌ثانیه صبر می‌کند تا دابل‌راست‌کلیک به‌جای باز کردن منو
  `doubleRightClickCommand` (پیش‌فرض: سوییچر تم) را اجرا کند.
- `entries`: آرایه‌ی ردیف‌ها. هر ردیف یکی از این‌هاست: `{ separator: true }`،
  `{ editMenu: true }`، یک ردیف `{ command }`، یا والد دارای `{ children: [...] }`.
  `key` کلید ترجمه در `i18n/<language>.json` را انتخاب می‌کند؛ `label` جایگزین و
  تنها فیلد لازم برای ردیف‌های سفارشی است. `icon` یک گلیف Nerd Font و `hint`
  اختیاری است.

اگر JSON خراب باشد، `entries` نباشد، یا ردیفی نه دستور داشته باشد نه فرزند،
OmaClick آن را نادیده می‌گیرد و به چیدمان توکار
[`config/MenuEntries.js`](config/MenuEntries.js) برمی‌گردد. دستورها با
`Util.execDetached` و به‌صورت جدا از شل، با کاربر و محیط خودتان اجرا می‌شوند.

روش پشتیبانی‌شده برای شخصی‌سازی منو، همان کانفیگ کاربری بالا است؛ فایل
`config/MenuEntries.js` فقط پیش‌فرض‌های توکار و جایگزین را نگه می‌دارد.

## حذف نصب

```sh
omarchy plugin remove io.github.shayanshahravi.omaclick
```

یا برای برگرداندن منوی دستیِ قبلی که `install.sh` بازنشسته کرده بود:

```sh
./uninstall.sh --restore-legacy
```

نسخه‌های پشتیبان در `~/.local/state/omaclick/backups/` نگه داشته می‌شوند؛ هیچ
چیزی بیرون از پوشه‌ی پلاگین تغییر نمی‌کند، پس حذف آن تنظیمات شما را دست نمی‌زند.

## چطور کار می‌کند

OmaClick یک پلاگین از نوع `service` است: فایل `Service.qml` داخل پروسه‌ی در حال
اجرای `omarchy-shell` (یعنی Quickshell) بارگذاری می‌شود.

- یک سطح شفاف تمام‌صفحه در لایه‌ی **bottom** که بعد از سطح والپیپر ساخته می‌شود،
  ورودی ماوس روی دسکتاپ خالی را می‌گیرد، بدون اینکه پنجره‌ها یا ویجت‌های لایه‌ی
  پایین را بپوشاند.
- یک سطح **تمام‌صفحه‌ی شفاف** در لایه‌ی **overlay** روی هر نمایشگر، کارت اصلی و کارت
  زیرمنو (`MenuCard.qml`) را به‌صورت آیتم‌های فرزند با مختصات `x`/`y` می‌کشد، پس
  سطح Wayland هنگام باز و بسته شدن زیرمنو تغییر اندازه نمی‌دهد. این سطح یک focus grab
  دارد تا کلیک بیرون و `Esc` آن را ببندد.
- محاسبه‌ی چیدمان هر کارت را داخل صفحه نگه می‌دارد، پایین‌تر از نوار بالا قرار
  می‌دهد و اگر سمت ترجیحی زیرمنو پر باشد آن را برمی‌گرداند.

این پلاگین پروسه‌ی دوم Quickshell باز نمی‌کند و فایل‌های تنظیمات Hyprland را
دست نمی‌زند.

## مجوز

[GNU General Public License v3.0 or later (GPL-3.0-or-later)](LICENSE)
© Shayan Shahravi. فایل [NOTICE](NOTICE) را ببینید: نسخه‌های پیشین (v1.0.0) و
مشارکت PR #1 از @jotenakis2 تحت لایسنس MIT دریافت شده‌اند و این اعتبار حفظ شده است.
