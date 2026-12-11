/* Vereinsgeschichte: Karte der Spielorte und Partie (/geschichte/), Lebenslinie (/geschichte/schlegel/).
   Ohne Bibliotheken und ohne externe Dienste. Geladen nur auf Seiten mit .scbb-hist (functions.php). */
/* Karte der Spielorte */
if (document.getElementById('map')) {
/* Koordinaten (Länge, Breite) – bei Bedarf hier korrigieren. Spielorte 3–6 und 8, Rhein und Brücken: OpenStreetMap (2026-12-11);
   Nr. 11: Gesamtschule laut OpenStreetMap; Spielort 1 und 10 = Ortsmitte, 9 = bei der Stiftskirche Vilich (geschätzt); Nr. 2, 7 und der Ausschnitt Niederdollendorf sind geschätzt. */
const P=(lon,lat)=>[(lon-7.03)*5893,(50.765-lat)*9300];
const Q=(lon,lat)=>[(lon-7.158)*35300,(50.700-lat)*55700];
const river=[[7.2025,50.6585],[7.1976,50.6642],[7.1909,50.6714],[7.1838,50.6792],[7.1763,50.6868],[7.1735,50.6922],[7.1718,50.6956],[7.1708,50.6975],[7.1683,50.7039],[7.1648,50.7078],[7.1604,50.7116],[7.1543,50.7146],[7.1485,50.7165],[7.1427,50.7181],[7.1351,50.7194],[7.1257,50.7215],[7.1189,50.7245],[7.1163,50.7263],[7.1135,50.7296],[7.1126,50.7313],[7.1104,50.7383],[7.1088,50.7427],[7.1069,50.7475],[7.1046,50.7517],[7.1011,50.7556],[7.0972,50.7577],[7.0893,50.7605],[7.0834,50.7636],[7.0734,50.7681]];
/* Brücken: Name, Anfang (links des Rheins), Ende (rechts des Rheins), Beschriftung (Länge, Breite, Ausrichtung) */
const bridges=[["Konrad-Adenauer-Brücke",[7.1394,50.7127],[7.1450,50.7195],[7.1375,50.7120,"end"]],["Kennedybrücke",[7.1066,50.7378],[7.1147,50.7387],[7.1046,50.7336,"end"]],["Friedrich-Ebert-Brücke",[7.0967,50.7552],[7.1039,50.7586],[7.1060,50.7592,"start"]]];
const towns=[["Bonn",7.092,50.7290,"end",26,1],["Beuel",7.1215,50.7300,"start",26,1],["Bad Godesberg",7.156,50.685,"end",26,1],["Tannenbusch",7.0437,50.7475,"middle",22,0],["Vilich",7.1235,50.7523,"end",22,0],["Vilich-Müldorf",7.1490,50.7560,"start",22,0],["Pützchen",7.1495,50.7431,"start",22,0],["Küdinghoven",7.1500,50.7295,"start",22,0],
 ["Oberkassel",7.1690,50.7125,"start",22,0],["Plittersdorf",7.1620,50.6985,"end",22,0],["Rheinaue",7.1330,50.7150,"end",22,0],["Niederdollendorf",7.1985,50.7018,"end",22,0]];
const S=[
 {n:1,pl:"Niederdollendorf",when:"bis um 1987/88",pos:[7.1775,50.6950],sub:[
   {k:"a",s:"Am Alten Brunnen",t:"Hotel Schäfer, später „Am Alten Brunnen“",w:"1965 · ab 1967/68 bis 1980",q:[7.1680,50.6962]},
   {k:"b",s:"Zum Anker",t:"Hotel Zum Anker am Rhein",w:"1965/66, Hochwasser!",q:[7.1634,50.6955]},
   {k:"c",s:"Dollendorfer Hof",t:"Dollendorfer Hof, Hauptstraße",w:"um 1967",q:[7.1673,50.6978]},
   {k:"d",s:"Jugendheim",t:"Jugendheim, Hauptstraße",w:"ab 1980",q:[7.1692,50.6940]},
   {k:"e",s:"Schachbrett",t:"Freiluftschachbrett am Rheinufer",w:"ab 1972",q:[7.1632,50.6975]}]},
 {n:2,pl:"Gaststätte „Zum Dorfkrug“, Limperich",when:"um 1987/88 bis 1989",pos:[7.142,50.724]},
 {n:3,pl:"Brückenforum, Friedrich-Breuer-Straße",when:"1989–2000",pos:[7.1151,50.7385]},
 {n:4,pl:"Gustav-Heinemann-Haus, Tannenbusch",when:"ab 1993, zweites Lokal",pos:[7.0437,50.7528]},
 {n:5,pl:"AWO Beuel, Neustraße 86",when:"2001–2003",pos:[7.1271,50.7357]},
 {n:6,pl:"Tenten – Haus der Begegnung, An der Wolfsburg 1",when:"seit 2003",pos:[7.1162,50.7454]},
 {n:7,pl:"Kasino des Bundesfinanzministeriums, Zugang Arminiusstraße",when:"Bonner Schachgesellschaft, um 1982 dienstags",pos:[7.096,50.747],bsg:1},
 {n:8,pl:"Ellerhof, Ellerstraße 48",when:"Bonner Schachgesellschaft, um 1982 donnerstags",pos:[7.0834,50.7384],bsg:1},
 {n:9,pl:"Katholisches Jugendheim, Vilich",when:"SG Vilich, 1973–1982",pos:[7.1280,50.7531],vil:1},
 {n:10,pl:"Spiellokal in Vilich-Müldorf",when:"SG Vilich, 1982 bis um 1984",pos:[7.1442,50.7567],vil:1},
 {n:11,pl:"Gesamtschule, Pützchen",when:"SG Vilich, ab etwa 1984",pos:[7.1486,50.7501],vil:1}
];
const farbe=s=>s.bsg?'var(--river)':s.vil?'var(--vilich)':'var(--red)';
const esc=s=>String(s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const curve=pts=>{let d=`M${pts[0][0]},${pts[0][1]}`;for(let i=1;i<pts.length;i++){const a=pts[i-1],b=pts[i];d+=` Q${a[0]},${a[1]} ${(a[0]+b[0])/2},${(a[1]+b[1])/2}`}const l=pts[pts.length-1];return d+` L${l[0]},${l[1]}`};
const F='font-family="Fira Sans,sans-serif"';
const svg=document.getElementById('map'),ins=document.getElementById('inset'),list=document.getElementById('stations');
const rd=curve(river.map(p=>P(...p)));
const [cx,cy]=P(...S[0].pos);
svg.innerHTML=`
<path d="${rd}" fill="none" stroke="var(--riverbg)" stroke-width="70" stroke-linecap="round"/>
<path d="${rd}" fill="none" stroke="var(--river)" stroke-width="34" stroke-linecap="round" opacity=".85"/>
${bridges.map(([n,von,bis,[lo,la,anker]])=>{const[x1,y1]=P(...von),[x2,y2]=P(...bis),[tx,ty]=P(lo,la);return`<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="var(--ink)" stroke-width="7" stroke-linecap="round" opacity=".6"/><text class="lbl" x="${tx}" y="${ty}" text-anchor="${anker}" fill="var(--mute)" ${F} font-size="18">${esc(n)}</text>`}).join('')}
<text x="${P(7.1800,50.6831)[0]}" y="${P(7.1800,50.6831)[1]}" fill="#fff" ${F} font-size="26" font-style="italic" font-weight="500" text-anchor="middle" dominant-baseline="middle" transform="rotate(59 ${P(7.1800,50.6831)[0]} ${P(7.1800,50.6831)[1]})">Rhein</text>
${towns.map(([t,lo,la,a,fs,b])=>{const[x,y]=P(lo,la);return`<text class="lbl" x="${x}" y="${y}" text-anchor="${a}" fill="${b?'var(--ink)':'var(--mute)'}" ${F} font-size="${fs}" font-weight="${b?800:500}">${esc(t)}</text>`}).join('')}
<rect x="${cx-48}" y="${cy-48}" width="96" height="96" rx="8" fill="none" stroke="var(--red)" stroke-width="2.5" stroke-dasharray="7 6"/>
<g transform="translate(40,860)"><line x1="0" y1="0" x2="${(0.01418*5893).toFixed(0)}" y2="0" stroke="var(--ink)" stroke-width="4"/><line x1="0" y1="-8" x2="0" y2="8" stroke="var(--ink)" stroke-width="3"/><line x1="${(0.01418*5893).toFixed(0)}" y1="-8" x2="${(0.01418*5893).toFixed(0)}" y2="8" stroke="var(--ink)" stroke-width="3"/><text x="0" y="30" fill="var(--mute)" ${F} font-size="17">1 km</text></g>
<g transform="translate(950,60)"><path d="M0,-30 L12,10 L0,2 L-12,10Z" fill="var(--ink)"/><text y="34" text-anchor="middle" fill="var(--ink)" ${F} font-size="18" font-weight="800">N</text></g>
${S.map(s=>{const[x,y]=P(...s.pos);return`<g class="mk" data-n="${s.n}"><circle cx="${x}" cy="${y}" r="36" fill="${farbe(s)}" opacity="0" class="halo"/><circle cx="${x}" cy="${y}" r="21" fill="${farbe(s)}" stroke="var(--bg)" stroke-width="4"/><text x="${x}" y="${y+8}" text-anchor="middle" fill="#fff" ${F} font-size="22" font-weight="800">${s.n}</text></g>`}).join('')}`;

const bank=[[7.1608,50.7005],[7.1620,50.698],[7.1628,50.6955],[7.1640,50.693],[7.1652,50.6915]].map(p=>Q(...p));
const water=`M-10,-10 L${bank.map(p=>p.join(',')).join(' L')} L-10,460 Z`;
const [h1,h2]=[Q(7.1662,50.7005),Q(7.1702,50.6915)];const hx=h1[0]+(372-h1[1])*(h2[0]-h1[0])/(h2[1]-h1[1])+12;
ins.innerHTML=`
<path d="${water}" fill="var(--river)" opacity=".8"/>
<polyline points="${bank.map(p=>p.join(',')).join(' ')}" fill="none" stroke="var(--riverbg)" stroke-width="10"/>
<line x1="${h1[0]}" y1="${h1[1]}" x2="${h2[0]}" y2="${h2[1]}" stroke="var(--line)" stroke-width="14" stroke-linecap="round"/>
<text class="lbl" x="${hx}" y="372" fill="var(--mute)" ${F} font-size="15" font-style="italic" transform="rotate(74 ${hx} 372)">Hauptstraße</text>
<text x="40" y="230" fill="#fff" ${F} font-size="22" font-style="italic" transform="rotate(74 40 230)">Rhein</text>
${S[0].sub.map(v=>{const[x,y]=Q(...v.q);return`<g class="mk2" data-n="1"><circle cx="${x}" cy="${y}" r="15" fill="var(--red)" stroke="var(--bg)" stroke-width="3"/><text x="${x}" y="${y+6}" text-anchor="middle" fill="#fff" ${F} font-size="16" font-weight="800">${v.k}</text><text class="lbl" x="${x+22}" y="${y+6}" fill="var(--ink)" ${F} font-size="16" font-weight="500">${esc(v.s)}</text></g>`}).join('')}
<text x="590" y="28" text-anchor="end" fill="var(--mute)" ${F} font-size="14">schematisch, Lage geschätzt</text>`;

list.innerHTML=S.map(s=>`<li tabindex="0" data-n="${s.n}"><span class="no" style="background:${farbe(s)}">${s.n}</span><div><div class="pl">${esc(s.pl)}</div><div class="when">${esc(s.when)}</div>${s.sub?`<ul class="sub">${s.sub.map(v=>`<li><b>${v.k}</b> ${esc(v.t)} · ${esc(v.w)}</li>`).join('')}</ul>`:''}</div></li>`).join('');
const pick=n=>{list.querySelectorAll('li[data-n]').forEach(li=>li.classList.toggle('on',li.dataset.n==n));svg.querySelectorAll('.mk').forEach(g=>g.querySelector('.halo').setAttribute('opacity',g.dataset.n==n?'.25':'0'))};
const on=e=>{const li=e.target.closest('li[data-n]');if(li)pick(li.dataset.n)};
list.addEventListener('mouseover',on);list.addEventListener('focusin',on);list.addEventListener('click',on);
const tap=e=>{const g=e.target.closest('.mk,.mk2');if(g)pick(g.dataset.n)};
svg.addEventListener('click',tap);ins.addEventListener('click',tap);

}

/* Partie Rosen – Frühbuss zum Nachspielen */
if (document.getElementById('board')) {
const G=[["rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR", "", "", ""], ["rnbqkbnr/pppppppp/8/8/2P5/8/PP1PPPPP/RNBQKBNR", "c4", "c2", "c4"], ["rnbqkbnr/pppppp1p/6p1/8/2P5/8/PP1PPPPP/RNBQKBNR", "g6", "g7", "g6"], ["rnbqkbnr/pppppp1p/6p1/8/2P5/2N5/PP1PPPPP/R1BQKBNR", "Sc3", "b1", "c3"], ["rnbqk1nr/ppppppbp/6p1/8/2P5/2N5/PP1PPPPP/R1BQKBNR", "Lg7", "f8", "g7"], ["rnbqk1nr/ppppppbp/6p1/8/2PP4/2N5/PP2PPPP/R1BQKBNR", "d4", "d2", "d4"], ["rnbqk1nr/ppp1ppbp/3p2p1/8/2PP4/2N5/PP2PPPP/R1BQKBNR", "d6", "d7", "d6"], ["rnbqk1nr/ppp1ppbp/3p2p1/8/2PPP3/2N5/PP3PPP/R1BQKBNR", "e4", "e2", "e4"], ["r1bqk1nr/pppnppbp/3p2p1/8/2PPP3/2N5/PP3PPP/R1BQKBNR", "Sd7", "b8", "d7"], ["r1bqk1nr/pppnppbp/3p2p1/8/2PPP3/2N5/PP2BPPP/R1BQK1NR", "Le2", "f1", "e2"], ["r1bqk1nr/pppn1pbp/3p2p1/4p3/2PPP3/2N5/PP2BPPP/R1BQK1NR", "e5", "e7", "e5"], ["r1bqk1nr/pppn1pbp/3p2p1/3Pp3/2P1P3/2N5/PP2BPPP/R1BQK1NR", "d5", "d4", "d5"], ["r1bqk1nr/1ppn1pbp/3p2p1/p2Pp3/2P1P3/2N5/PP2BPPP/R1BQK1NR", "a5", "a7", "a5"], ["r1bqk1nr/1ppn1pbp/3p2p1/p2Pp3/2P1P3/2N1B3/PP2BPPP/R2QK1NR", "Le3", "c1", "e3"], ["r1bqk1nr/1ppn1p1p/3p2pb/p2Pp3/2P1P3/2N1B3/PP2BPPP/R2QK1NR", "Lh6", "g7", "h6"], ["r1bqk1nr/1ppn1p1p/3p2pB/p2Pp3/2P1P3/2N5/PP2BPPP/R2QK1NR", "Lxh6", "e3", "h6"], ["r1bqk2r/1ppn1p1p/3p2pn/p2Pp3/2P1P3/2N5/PP2BPPP/R2QK1NR", "Sxh6", "g8", "h6"], ["r1bqk2r/1ppn1p1p/3p2pn/p2Pp3/2P1P3/2N5/PP1QBPPP/R3K1NR", "Dd2", "d1", "d2"], ["r1bqk1nr/1ppn1p1p/3p2p1/p2Pp3/2P1P3/2N5/PP1QBPPP/R3K1NR", "Sg8", "h6", "g8"], ["r1bqk1nr/1ppn1p1p/3p2p1/p2Pp3/2P1P2P/2N5/PP1QBPP1/R3K1NR", "h4", "h2", "h4"], ["r1bqk1nr/1ppn1p2/3p2p1/p2Pp2p/2P1P2P/2N5/PP1QBPP1/R3K1NR", "h5", "h7", "h5"], ["r1bqk1nr/1ppn1p2/3p2p1/p2Pp2p/2P1P2P/2N5/PP1QBPP1/2KR2NR", "O-O-O", "e1", "c1"], ["r1bqk2r/1ppn1p2/3p1np1/p2Pp2p/2P1P2P/2N5/PP1QBPP1/2KR2NR", "Sgf6", "g8", "f6"], ["r1bqk2r/1ppn1p2/3p1np1/p2Pp2p/2P1P2P/2N4N/PP1QBPP1/2KR3R", "Sh3", "g1", "h3"], ["r1bqk2r/1pp2p2/3p1np1/p1nPp2p/2P1P2P/2N4N/PP1QBPP1/2KR3R", "Sc5", "d7", "c5"], ["r1bqk2r/1pp2p2/3p1np1/p1nPp1Np/2P1P2P/2N5/PP1QBPP1/2KR3R", "Sg5", "h3", "g5"], ["r1bq1rk1/1pp2p2/3p1np1/p1nPp1Np/2P1P2P/2N5/PP1QBPP1/2KR3R", "O-O", "e8", "g8"], ["r1bq1rk1/1pp2p2/3p1np1/p1nPp1Np/2P1P2P/2N2P2/PP1QB1P1/2KR3R", "f3", "f2", "f3"], ["r1bq1rk1/1pp2p2/3p1np1/2nPp1Np/p1P1P2P/2N2P2/PP1QB1P1/2KR3R", "a4", "a5", "a4"], ["r1bq1rk1/1pp2p2/3p1np1/2nPp1Np/p1P1P2P/2N2P2/PP1QB1P1/2KR2R1", "Thg1", "h1", "g1"], ["r2q1rk1/1ppb1p2/3p1np1/2nPp1Np/p1P1P2P/2N2P2/PP1QB1P1/2KR2R1", "Ld7", "c8", "d7"], ["r2q1rk1/1ppb1p2/3p1np1/2nPp1Np/p1P1P1PP/2N2P2/PP1QB3/2KR2R1", "g4", "g2", "g4"], ["3q1rk1/1ppb1p2/r2p1np1/2nPp1Np/p1P1P1PP/2N2P2/PP1QB3/2KR2R1", "Ta6", "a8", "a6"], ["3q1rk1/1ppb1p2/r2p1np1/2nPp1Np/p1P1P1PP/2N2P2/PP1QB3/2K2RR1", "Tdf1", "d1", "f1"], ["3q1rk1/1ppb1p2/1r1p1np1/2nPp1Np/p1P1P1PP/2N2P2/PP1QB3/2K2RR1", "Tb6", "a6", "b6"], ["3q1rk1/1ppb1p2/1r1p1np1/2nPp1Np/p1P1P1PP/2N2P2/PPKQB3/5RR1", "Kc2", "c1", "c2"], ["q4rk1/1ppb1p2/1r1p1np1/2nPp1Np/p1P1P1PP/2N2P2/PPKQB3/5RR1", "Da8", "d8", "a8"], ["q4rk1/1ppb1p2/1r1p1np1/2nPp1Np/p1P1PPPP/2N5/PPKQB3/5RR1", "f4", "f3", "f4"], ["q4rk1/1pp2p2/1r1p1np1/2nPp1Np/p1P1PPbP/2N5/PPKQB3/5RR1", "Lxg4", "d7", "g4"], ["q4rk1/1pp2p2/1r1p1np1/2nPpPNp/p1P1P1bP/2N5/PPKQB3/5RR1", "f5", "f4", "f5"], ["5rk1/1pp2p2/1r1p1np1/q1nPpPNp/p1P1P1bP/2N5/PPKQB3/5RR1", "Da5", "a8", "a5"], ["5rk1/1pp2p2/1r1p1np1/q1nPpPNp/p1P1P1BP/2N5/PPKQ4/5RR1", "Lxg4", "e2", "g4"], ["5rk1/1pp2p2/1r1p1np1/q1nPpPN1/p1P1P1pP/2N5/PPKQ4/5RR1", "hxg4", "h5", "g4"], ["5rk1/1pp2p2/1r1p1nP1/q1nPp1N1/p1P1P1pP/2N5/PPKQ4/5RR1", "fxg6", "f5", "g6"], ["5rk1/1pp5/1r1p1np1/q1nPp1N1/p1P1P1pP/2N5/PPKQ4/5RR1", "fxg6", "f7", "g6"], ["5rk1/1pp5/1r1pNnp1/q1nPp3/p1P1P1pP/2N5/PPKQ4/5RR1", "Se6", "g5", "e6"], ["5rk1/1pp5/1r1pNnp1/2nPp3/pqP1P1pP/2N5/PPKQ4/5RR1", "Db4", "a5", "b4"], ["5Nk1/1pp5/1r1p1np1/2nPp3/pqP1P1pP/2N5/PPKQ4/5RR1", "Sxf8", "e6", "f8"], ["5Nk1/1pp5/1r1p2p1/2nPp3/pqP1n1pP/2N5/PPKQ4/5RR1", "Sfxe4", "f6", "e4"], ["5Nk1/1pp5/1r1p2p1/2nPp3/pqP1n1pP/2N5/PPK5/2Q2RR1", "Dc1", "d2", "c1"], ["5Nk1/1pp5/1r1p2p1/2nPp3/p1q1n1pP/2N5/PPK5/2Q2RR1", "Dxc4", "b4", "c4"], ["5Nk1/1pp5/1r1p2p1/2nPp3/p1q1n1pP/2N1Q3/PPK5/5RR1", "De3", "c1", "e3"], ["5Nk1/1pp5/1r1p2p1/2nPp3/2q1n1pP/p1N1Q3/PPK5/5RR1", "a3", "a4", "a3"], ["5Nk1/1pp5/1r1p2p1/2nPp3/2q1n1pP/p1N1Q3/PPK5/1R4R1", "Tb1", "f1", "b1"], ["5Nk1/1pp5/3p2p1/2nPp3/2q1n1pP/p1N1Q3/PrK5/1R4R1", "Txb2+", "b6", "b2"], ["5Nk1/1pp5/3p2p1/2nPp3/2q1n1pP/p1N1Q3/PRK5/6R1", "Txb2", "b1", "b2"], ["5Nk1/1pp5/3p2p1/2nPp3/2q1n1pP/2N1Q3/PpK5/6R1", "axb2", "a3", "b2"], ["5Nk1/1pp5/3p2p1/2nPp3/2q1n1pP/2N1Q3/PpK5/1R6", "Tb1", "g1", "b1"], ["5Nk1/1pp5/3p2p1/2nPp3/2q3pP/2n1Q3/PpK5/1R6", "Sxc3", "e4", "c3"], ["5Nk1/1pp5/3p2p1/2nPp3/2q3pP/2Q5/PpK5/1R6", "Dxc3", "e3", "c3"], ["5Nk1/1pp5/3p2p1/2nPp3/4q1pP/2Q5/PpK5/1R6", "De4+", "c4", "e4"], ["5Nk1/1pp5/3p2p1/2nPp3/4q1pP/2Q5/Pp1K4/1R6", "Kd2", "c2", "d2"], ["5Nk1/1pp5/3p2p1/2nPp3/6pP/2Q5/Pp1K4/1q6", "Dxb1", "e4", "b1"]],NT={"14": ["!?", "Ein interessanter, aber zweifelhafter Läufertausch."], "28": ["!", "Schwarz eröffnet den Angriff am Damenflügel."], "29": ["?", "Besser war 15.Tdg1 oder 15.g4."], "32": ["!", "Der Turm schwenkt über a6 nach b6."], "35": ["?", "Besser war 18.Kb1."], "36": ["!", "Die Dame will über a5 nach b4."], "45": ["!", "Weiß droht Dh6."], "46": ["!", ""], "47": ["?", "Mit 24.Dh6! hätte Weiß das Gleichgewicht halten können."], "48": ["!!", "Das Springeropfer sprengt die weiße Königsstellung."], "50": ["", "Schwarz droht Dd3# und a3."], "51": ["", "Die Dame deckt c3."], "52": ["!", ""], "54": ["!", "Der Turm opfert sich, der b-Bauer marschiert."], "57": ["?", "Zäher war 29.Se6!, doch auch dann gewinnt Schwarz."], "62": ["", "Weiß gab auf. 0–1"]};
const bd=document.getElementById('board'),mv=document.getElementById('moves'),nt=document.getElementById('gnote'),box=document.getElementById('game');
const GL={k:'\u265A',q:'\u265B',r:'\u265C',b:'\u265D',n:'\u265E',p:'\u265F'};
let i=0,flip=true;
mv.innerHTML=G.slice(1).map((x,k)=>{const p=k+1,w=p%2===1,s=(NT[p]||['',''])[0];return (w?`<span class="n">${(p+1)/2}.</span>`:'')+`<span class="m${s?' c':''}" data-p="${p}">${x[1]}${s}</span> `}).join('');
function draw(){
  const rows=G[i][0].split('/').map(r=>r.replace(/\d/g,d=>'.'.repeat(+d)));
  const hl=[G[i][2],G[i][3]];let h='';
  for(let a=0;a<8;a++)for(let b=0;b<8;b++){
    const r=flip?7-a:a,f=flip?7-b:b,c=rows[r][f],sq='abcdefgh'[f]+(8-r);
    const pc=c==='.'?'':`<span class="pc ${c===c.toUpperCase()?'w':'b'}">${GL[c.toLowerCase()]}\uFE0E</span>`;
    const crd=(a===7?`<span class="crd f">${'abcdefgh'[f]}</span>`:'')+(b===0?`<span class="crd r">${8-r}</span>`:'');
    h+=`<div class="sq ${(r+f)%2?'d':'l'}${hl.includes(sq)?' hl':''}">${pc}${crd}</div>`}
  bd.innerHTML=h;
  mv.querySelectorAll('.m').forEach(e=>e.classList.toggle('on',+e.dataset.p===i));
  const on=mv.querySelector('.m.on');if(on)on.scrollIntoView({block:'nearest'});
  const n=NT[i];
  nt.textContent=i===0?'Mit ▶ oder den Pfeiltasten durch die Partie gehen, oder einen Zug anklicken.':(n&&n[1]?`${Math.ceil(i/2)}${i%2?'.':'…'}${G[i][1]}${n[0]} – ${n[1]}`:`${Math.ceil(i/2)}${i%2?'.':'…'}${G[i][1]}${n?n[0]:''}`);
}
const go=a=>{if(a==='f'){flip=!flip}else if(a==='0'){i=0}else if(a==='99'){i=G.length-1}else{i=Math.max(0,Math.min(G.length-1,i+(+a)))}draw()};
box.querySelector('.ctl').addEventListener('click',e=>{const b=e.target.closest('button');if(b)go(b.dataset.a)});
mv.addEventListener('click',e=>{const m=e.target.closest('.m');if(m){i=+m.dataset.p;draw()}});
box.tabIndex=0;box.addEventListener('keydown',e=>{if(e.key==='ArrowRight'){go('1');e.preventDefault()}else if(e.key==='ArrowLeft'){go('-1');e.preventDefault()}});
draw();
}

/* Lebenslinie Schlegel */
if (document.getElementById('axis')) {
const A=1767,B=1845,pct=y=>((y-A)/(B-A)*100).toFixed(2)+'%';
const ax=document.getElementById('axis'),tk=document.getElementById('ticks');
ax.innerHTML=`<div class="span" style="left:${pct(1818)};right:0"></div><div class="club" style="left:${pct(1818)};width:calc(${pct(1821)} - ${pct(1818)} + 4px)"><b>Schachclub</b></div>`;
const T=[[1767,'Geburt',''],[1797,'Shakespeare','opt'],[1804,'mit de Staël','opt'],[1818,'Professor in Bonn',''],[1825,'Rektor','opt'],[1845,'Tod in Bonn','']];
tk.innerHTML=T.map(([y,t,c],k)=>`<div class="tk ${c}" style="left:${pct(y)};${k===0?'transform:none;text-align:left;--x:0':k===T.length-1?'transform:translateX(-100%);text-align:right;--x:calc(100% - 2px)':''}"><strong>${y}</strong>${t}</div>`).join('');
}
