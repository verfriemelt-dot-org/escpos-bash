# escpos-bash

A small Bash-only ESC/POS utility that writes directly to a printer device. It uses no external runtime dependencies.

Set `PRINTER` to your device path (defaults to `/dev/usb/lp1`):

```bash
PRINTER=/dev/usb/lp1 ./escpos print "Hello, printer"
printf 'Hello from stdin\n' | PRINTER=/dev/usb/lp1 ./escpos print
```

Global options can be placed before or after the command:

```bash
printf 'Receipt\n' | PRINTER=/dev/usb/lp1 ./escpos --feed-before 2 print --feed-after 4 --cut
```

## ACME Shop receipt example

On my TM-T88V with 80 mm paper, Font 0 fits 42 characters per line and Font 1 fits 56.

<p align="center">
  <img src="img/demo.png" alt="Printed ACME Shop receipt">
</p>

```bash
export PRINTER=/dev/usb/lp5
./escpos init
./escpos speed 1
./escpos align center
./escpos barcode ACME1042
./escpos feed 1
./escpos linespacing 0 # minimal linespacing is always the font height during printing
./escpos --font 1 print <<'EOF'
                                _                  
                               | |                
  __ _  ___ _ __ ___   ___  ___| |__   ___  _ __  
 / _` |/ __| '_ ` _ \ / _ \/ __| '_ \ / _ \| '_ \ 
| (_| | (__| | | | | |  __/\__ \ | | | (_) | |_) |
 \__,_|\___|_| |_| |_|\___||___/_| |_|\___/| .__/ 
                                           | |    
                                           |_|    
EOF
./escpos linespacing # resets back to default
./escpos print '42 Market Street'
./escpos print '10115 Berlin | +49 30 555 1042'
./escpos print 'VAT ID: DE123456789'
./escpos font 0
./escpos align left
./escpos print '------------------------------------------'
./escpos font 1
./escpos print 'Receipt: 1042'
./escpos print 'Date: 2026-11-11 10:42 | Cashier: Alex'
./escpos print '------------------------------------------------------'
printf '%-4s %-30s %8s %11s\n' 'QTY' 'ITEM' 'UNIT' 'TOTAL' \
    '2' 'Coffee' '2.90' '5.80' \
    '1' 'Sourdough bread' '3.49' '3.49' \
    '1' 'Whole milk' '1.19' '1.19' \
    '1' 'Apples (1 kg)' '2.49' '2.49' \
    '1' 'Black tea' '3.95' '3.95' | ./escpos print
./escpos font 0
./escpos print '------------------------------------------'
printf '%-29s %12s\n' 'Net amount' '15.26 EUR' \
    'VAT 7% included' '0.73 EUR' \
    'VAT 19% included' '0.93 EUR' | ./escpos print
./escpos underline 1
./escpos emphasize 1
printf '%-29s %12s\n' 'TOTAL (incl. VAT)' '16.92 EUR' | ./escpos print
./escpos emphasize 0
./escpos underline 0
printf '%-29s %12s\n' 'Cash received' '20.00 EUR' \
    'Change' '3.08 EUR' | ./escpos print
./escpos print 'Prices include VAT.'

./escpos feed 1
./escpos align center
./escpos emphasize 0
./escpos qrcode 'https://example.com/receipts/1042'
./escpos emphasize 1
./escpos print 'Thank you for shopping at ACME!'
./escpos cut
```

Run `./escpos help` for the full command list. Bash cannot represent NUL bytes in arguments or variables; use `command NUL` when sending that control byte.

Run the byte-output tests with:

```bash
bash tests/run.sh
```

## Character code pages (TM-T88V)

Select a character table by its ESC/POS number:

```bash
./escpos init
./escpos codepage 19
printf 'ß ä ö ü Ä Ö Ü « » €\n' | iconv -f UTF-8 -t CP858 | ./escpos print
```

CP850 (2), Windows-1252 (16), and CP858 (19) support German umlauts,
`ß`, `«`, and `»`. CP858 and Windows-1252 also support `€`.
The command only selects the printer's table; it does not convert input.
Convert UTF-8 text with `iconv` to the matching encoding before printing.
Select the table after `init` or `--init`, which resets the selection.

Supported table numbers (see Epson's [ESC t reference](https://download4.epson.biz/sec_pubs/pos/reference_en/escpos/esc_lt.html)):

| Number | Character table |
| --- | --- |
| 0 | PC437 (USA, Standard Europe) |
| 1 | Katakana |
| 2 | PC850 (Multilingual) |
| 3 | PC860 (Portuguese) |
| 4 | PC863 (Canadian French) |
| 5 | PC865 (Nordic) |
| 11 | PC851 |
| 12 | PC853 |
| 13 | PC857 |
| 14 | PC737 |
| 15 | ISO-8859-7 |
| 16 | Windows-1252 |
| 17 | PC866 |
| 18 | PC852 |
| 19 | PC858 |
| 20 | Thai Character Code 42 |
| 21 | Thai Character Code 11 |
| 26 | Thai Character Code 18 |
| 30 | TCVN-3 (Vietnamese I) |
| 31 | TCVN-3 (Vietnamese II) |
| 32 | PC720 |
| 33 | PC775 |
| 34 | PC855 |
| 35 | PC861 |
| 36 | PC862 |
| 37 | PC864 |
| 38 | PC869 |
| 39 | ISO-8859-2 |
| 40 | ISO-8859-15 |
| 41 | PC1098 |
| 42 | PC1118 |
| 43 | PC1119 |
| 44 | PC1125 |
| 45 | Windows-1250 |
| 46 | Windows-1251 |
| 47 | Windows-1253 |
| 48 | Windows-1254 |
| 49 | Windows-1255 |
| 50 | Windows-1256 |
| 51 | Windows-1257 |
| 52 | Windows-1258 |
| 53 | RK1048 |
| 255 | Space page (blank extended-character glyphs) |

South Asia models support 0-5, 11-21, 26, and 30-53. Other models also
support page 255. Page 255 leaves the
extended-character area (bytes 0x80-0xFF) blank; it is not suitable for umlauts.

## Links:

 * https://download4.epson.biz/sec_pubs/pos/reference_en/escpos/commands.html
 * https://download4.epson.biz/sec_pubs/pos/reference_en/escpos/tmt88v.html
 * https://download4.epson.biz/sec_pubs/pos/reference_en/escpos/esc_lt.html
