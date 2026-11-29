#!/usr/bin/env bash
# Migration: PDFs der Vereinszeitung „En passant“ (99 Ausgaben 1989–2025, ca. 486 MB) von scbb.de/verein/en-passant/
# nach wp-content/uploads/en-passant/ laden (einheitliche Namen ep-JJJJ-N.pdf). Die Seite /ueber/en-passant/
# (content/en-passant.html) verlinkt dorthin. Die PDFs liegen bewusst NICHT im Repo (Größe); gesichert über die
# Backups des Webspace. Wiederholbar: vorhandene Dateien werden übersprungen.
# Ausführen: ssh <ssh-benutzer>@<ssh-host> 'bash -s' < migrations/015-en-passant-pdfs.sh
set -euo pipefail

WP_PATH="${WP_PATH:-$HOME/public}"
ZIEL="$WP_PATH/wp-content/uploads/en-passant"
mkdir -p "$ZIEL"
neu=0; da=0; fehler=0
while read -r datei url; do
  [ -n "$datei" ] || continue
  if [ -s "$ZIEL/$datei" ]; then da=$((da+1)); continue; fi
  tmp="${ZIEL:?}/${datei:?}.tmp"
  if curl -sfL --retry 3 -o "$tmp" "$url" && head -c 4 "$tmp" | grep -q '%PDF'; then
    mv "$tmp" "$ZIEL/$datei"; neu=$((neu+1))
  else
    rm -f "${ZIEL:?}/${datei:?}.tmp"; echo "FEHLER: $datei <- $url"; fehler=$((fehler+1))
  fi
done <<'LISTE'
ep-2025-1.pdf https://scbb.de/wp-content/uploads/2026/01/ep_2025_01.pdf
ep-2024-1.pdf https://scbb.de/wp-content/uploads/2025/01/ep_2024_01.pdf
ep-2023-1.pdf https://scbb.de/wp-content/uploads/2024/01/ep_2023_01.pdf
ep-2022-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2022_01.pdf
ep-2021-1.pdf https://scbb.de/wp-content/uploads/2021/12/ep_2021_01.pdf
ep-2020-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2020_01.pdf
ep-2019-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2019_01.pdf
ep-2018-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2018_01.pdf
ep-2017-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2017_01.pdf
ep-2016-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2016_01.pdf
ep-2015-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep-2015_01.pdf
ep-2014-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2014_01.pdf
ep-2013-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_201301.pdf
ep-2012-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2012_2.pdf
ep-2012-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_201201.pdf
ep-2011-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2011_2.pdf
ep-2011-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2011_01.pdf
ep-2010-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2010_03.pdf
ep-2010-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2010_02.pdf
ep-2010-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2010_01.pdf
ep-2009-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2009_03.pdf
ep-2009-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2009_02.pdf
ep-2009-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2009_01.pdf
ep-2008-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2008_03.pdf
ep-2008-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2008_02.pdf
ep-2008-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2008_01.pdf
ep-2007-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2007_02.pdf
ep-2007-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2007_01.pdf
ep-2006-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2006_04.pdf
ep-2006-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2006_03.pdf
ep-2006-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2006_02.pdf
ep-2006-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2006_01.pdf
ep-2005-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2005_04.pdf
ep-2005-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2005_03.pdf
ep-2005-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2005_02.pdf
ep-2005-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2005_01.pdf
ep-2004-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2004_04.pdf
ep-2004-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2004_03.pdf
ep-2004-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2004_02.pdf
ep-2004-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2004_01.pdf
ep-2003-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2003_04.pdf
ep-2003-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2003_03.pdf
ep-2003-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2003_02.pdf
ep-2003-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2003_01.pdf
ep-2002-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2002_04.pdf
ep-2002-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2002_03.pdf
ep-2002-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2002_02.pdf
ep-2002-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2002_01.pdf
ep-2001-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2001_04.pdf
ep-2001-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2001_03.pdf
ep-2001-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2001_02.pdf
ep-2001-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2001_01.pdf
ep-2000-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2000_04.pdf
ep-2000-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2000_03.pdf
ep-2000-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2000_02.pdf
ep-2000-1.pdf https://scbb.de/wp-content/uploads/2015/06/ep_2000_01.pdf
ep-1999-4.pdf https://scbb.de/wp-content/uploads/2015/06/ep_1999_04.pdf
ep-1999-3.pdf https://scbb.de/wp-content/uploads/2015/06/ep_1999_03.pdf
ep-1999-2.pdf https://scbb.de/wp-content/uploads/2015/06/ep_1999_02.pdf
ep-1999-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_99_1.pdf
ep-1998-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_98_3.pdf
ep-1998-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_98_2.pdf
ep-1998-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_98_1.pdf
ep-1997-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_97_4.pdf
ep-1997-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_97_3.pdf
ep-1997-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_97_2.pdf
ep-1997-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_97_1.pdf
ep-1996-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_96_4.pdf
ep-1996-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_96_3.pdf
ep-1996-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_96_2.pdf
ep-1996-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_96_1.pdf
ep-1995-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_95_4.pdf
ep-1995-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_95_3.pdf
ep-1995-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_95_2.pdf
ep-1995-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_95_1.pdf
ep-1994-6.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_6.pdf
ep-1994-5.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_5.pdf
ep-1994-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_4.pdf
ep-1994-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_3.pdf
ep-1994-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_2.pdf
ep-1994-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_94_1.pdf
ep-1993-6.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_6.pdf
ep-1993-5.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_5.pdf
ep-1993-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_4.pdf
ep-1993-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_3.pdf
ep-1993-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_2.pdf
ep-1993-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_93_1.pdf
ep-1992-6.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_6.pdf
ep-1992-5.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_5.pdf
ep-1992-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_4.pdf
ep-1992-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_3.pdf
ep-1992-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_2.pdf
ep-1992-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_92_1.pdf
ep-1991-5.pdf https://scbb.de/wp-content/uploads/2020/12/ep_91_5.pdf
ep-1991-4.pdf https://scbb.de/wp-content/uploads/2020/12/ep_91_4.pdf
ep-1991-3.pdf https://scbb.de/wp-content/uploads/2020/12/ep_91_3.pdf
ep-1991-2.pdf https://scbb.de/wp-content/uploads/2020/12/ep_91_2.pdf
ep-1991-1.pdf https://scbb.de/wp-content/uploads/2020/12/ep_91_1.pdf
ep-1989.pdf https://scbb.de/wp-content/uploads/2020/12/ep_89.pdf
LISTE
echo "Fertig: $neu neu, $da schon vorhanden, $fehler Fehler. Belegt: $(du -sh "$ZIEL" | cut -f1)"
[ "$fehler" -eq 0 ]
