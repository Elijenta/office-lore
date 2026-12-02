/* 📖 De Kroniek: the Lore page as a big book you can leaf through (lore/lorebook.js).
   The whole book lives in a shadow root, so the app's styles can't touch it and it can't touch the app.
   The app hands it a plain list of stories (see loreBookItems() in index.html) and a few handlers:
   { react(kind, id, type), add(kind), edit(kind, id), del(kind, id) }.
   The element is kept alive between renders: renderPage() throws the page away on every refresh, and this way a book that is
   open at page 7 stays open at page 7 (only a real change in the stories rebuilds it). */
(function(){
'use strict';

const CSS = `
  *{box-sizing:border-box}
  :host{display:block;--ink:#2b2320;--paper:#f7ecd2;--paper2:#ecd9ae;--gold:#e5b44c;--gold2:#a8741c;--wine:#5e1f2a;--wine2:#3d1219;--red:#b3342f}
  .table{position:relative;font-family:Fredoka,sans-serif;color:var(--ink);overflow-x:clip;border-radius:22px;padding:16px 12px 18px;box-shadow:inset 0 0 0 3px #2b1608,0 6px 18px rgba(0,0,0,.25);
    /* a wooden table, a candle glowing top left */
    background:
      radial-gradient(ellipse 50% 40% at 12% 8%,rgba(255,214,120,.55),transparent 70%),
      radial-gradient(ellipse at 50% 55%,transparent 45%,rgba(20,8,0,.55) 100%),
      repeating-linear-gradient(90deg,rgba(0,0,0,.10) 0 2px,transparent 2px 190px),
      repeating-linear-gradient(0deg,rgba(255,255,255,.035) 0 1px,transparent 1px 7px),
      linear-gradient(180deg,#7a4a26,#5d3519 60%,#4a2a14)}
  button{font-family:inherit;color:inherit;cursor:pointer}

  /* ---------- the bookmarks (filters) ---------- */
  .tabs{display:flex;gap:6px;flex-wrap:wrap;justify-content:center;margin:0 0 14px}
  .tab{position:relative;padding:6px 14px 8px;border:3px solid var(--ink);border-radius:10px 10px 4px 4px;background:var(--c,#f7ecd2);font-weight:700;font-size:14px;box-shadow:0 3px 0 var(--ink);transition:transform .15s}
  .tab:hover{transform:translateY(-2px)}
  .tab.on{transform:translateY(3px);box-shadow:0 0 0 var(--ink);filter:saturate(1.15)}
  .tab small{margin-left:5px;padding:0 6px;border-radius:99px;background:rgba(255,255,255,.65);font-size:11px}

  /* ---------- the book ---------- */
  .stage{position:relative;display:flex;justify-content:center;padding:6px 0 30px}
  .book{position:relative;width:min(100%,1040px,calc((100vh - 270px)*1.5));aspect-ratio:3/2;perspective:2600px;container-type:inline-size;transition:transform .9s cubic-bezier(.5,.1,.2,1);--w:calc(50cqw)}
  .book.single{width:min(100%,470px,calc((100vh - 250px)*.75));aspect-ratio:3/4;--w:calc(100cqw)}
  .book.closed{transform:translateX(-25%)}
  .book.single.closed{transform:none}
  .book.ended:not(.single){transform:translateX(25%)}
  .book.ended .block.r,.book.ended .hit.r{display:none}
  .book.ended::before{right:50%}
  .book::before{content:"";position:absolute;inset:3% -1.2% -3.5% -1.2%;border-radius:2% 2% 2.5% 2.5%;background:linear-gradient(180deg,#4a1219,#2d0b10);box-shadow:0 2.5cqw 5cqw rgba(0,0,0,.55),inset 0 0 0 .35cqw #17060a;z-index:0;transition:opacity .6s}
  .book.closed::before{opacity:0}
  .block{position:absolute;top:1.6%;bottom:-1.6%;width:50%;z-index:0;background:repeating-linear-gradient(0deg,#e8d6ab 0 .25cqw,#c9b283 .25cqw .5cqw);box-shadow:inset 0 0 0 .2cqw rgba(0,0,0,.25)}
  .block.l{left:0;transform:translateX(-.9cqw);border-radius:.8cqw 0 0 .8cqw}
  .block.r{right:0;transform:translateX(.9cqw);border-radius:0 .8cqw .8cqw 0}
  .book.closed .block.l{display:none}
  .book.single .block.l{display:none}
  .book.single .block.r{width:100%;transform:translateX(.9cqw)}
  .leaf{position:absolute;right:0;top:0;width:50%;height:100%;transform-origin:left center;transform-style:preserve-3d;transition:transform 1s cubic-bezier(.45,.05,.25,1)}
  .book.single .leaf{width:100%}
  .leaf.flipped{transform:rotateY(-180deg)}
  .book.single .leaf.flipped{transform:rotateY(-120deg);opacity:0;pointer-events:none;transition:transform .9s cubic-bezier(.45,.05,.25,1),opacity .5s .35s}
  .nofx .leaf,.nofx.book{transition:none!important}
  .face{position:absolute;inset:0;backface-visibility:hidden;-webkit-backface-visibility:hidden;overflow:hidden;color:var(--ink)}
  .face.back{transform:rotateY(180deg)}
  .leaf.turn .face::after{content:"";position:absolute;inset:0;pointer-events:none;background:linear-gradient(90deg,rgba(0,0,0,.4),transparent 70%);animation:shade 1s ease-in-out}
  @keyframes shade{0%,100%{opacity:0}45%{opacity:1}}

  /* paper */
  .page{background:
      linear-gradient(90deg,rgba(90,50,10,.30),rgba(90,50,10,.07) 7%,transparent 16%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='180' height='180'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.75' numOctaves='2' stitchTiles='stitch'/%3E%3CfeColorMatrix values='0 0 0 0 .45 0 0 0 0 .32 0 0 0 0 .14 0 0 0 .13 0'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"),
      radial-gradient(ellipse at 50% 40%,#fbf1d9,#f3e3bd 85%);
    padding:calc(var(--w)*.08) calc(var(--w)*.085) calc(var(--w)*.1) calc(var(--w)*.1);display:flex;flex-direction:column}
  .face.back .page,.page.left{background:
      linear-gradient(270deg,rgba(90,50,10,.30),rgba(90,50,10,.07) 7%,transparent 16%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='180' height='180'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.75' numOctaves='2' stitchTiles='stitch'/%3E%3CfeColorMatrix values='0 0 0 0 .45 0 0 0 0 .32 0 0 0 0 .14 0 0 0 .13 0'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"),
      radial-gradient(ellipse at 50% 40%,#fbf1d9,#f3e3bd 85%);
    padding:calc(var(--w)*.08) calc(var(--w)*.1) calc(var(--w)*.1) calc(var(--w)*.085)}
  .page{position:absolute;inset:0}
  .pno{position:absolute;bottom:calc(var(--w)*.025);font:700 calc(var(--w)*.04) Caveat,cursive;color:#8a6a3a}
  .page.right .pno{right:calc(var(--w)*.09)}.page.left .pno{left:calc(var(--w)*.09)}
  .ph{display:flex;align-items:center;justify-content:space-between;margin-bottom:calc(var(--w)*.03)}
  .kind{padding:calc(var(--w)*.008) calc(var(--w)*.026);border:calc(var(--w)*.006) solid var(--ink);border-radius:99px;background:#ddd0ff;font-weight:700;font-size:calc(var(--w)*.026)}
  .kind.q{background:#ffe58a}
  .tools{display:flex;gap:calc(var(--w)*.012)}
  .tools button{width:calc(var(--w)*.07);height:calc(var(--w)*.07);border:calc(var(--w)*.005) solid var(--ink);border-radius:50%;background:#fff8ef;font-size:calc(var(--w)*.032);padding:0;line-height:1;opacity:.75}
  .tools button:hover{opacity:1;background:#ffe58a}
  .title{margin:calc(var(--w)*.01) 0 0;font:400 calc(var(--w)*.068)/1.05 Chewy,cursive;color:#5a1d22;text-wrap:balance}
  .title.small{font-size:calc(var(--w)*.05)}
  .more{margin-top:calc(var(--w)*.02);text-align:right;font:700 calc(var(--w)*.042) Caveat,cursive;color:#7a4a22}
  .orn{margin:calc(var(--w)*.012) 0;text-align:center;color:#a8741c;font-size:calc(var(--w)*.05);letter-spacing:.3em;line-height:1}
  .orn::before,.orn::after{content:"";display:inline-block;width:22%;height:calc(var(--w)*.004);margin:0 4%;vertical-align:middle;background:linear-gradient(90deg,transparent,#a8741c,transparent)}
  .body{margin:0;font:400 calc(var(--w)*.037)/1.55 Lora,serif;color:#33261c;text-align:left;hyphens:auto;flex:1;overflow:hidden}
  .body.drop::first-letter{float:left;margin:calc(var(--w)*.005) calc(var(--w)*.02) 0 0;font:400 calc(var(--w)*.15)/.8 Chewy,cursive;color:var(--red);text-shadow:calc(var(--w)*.004) calc(var(--w)*.004) 0 rgba(0,0,0,.18)}
  .foot{display:flex;align-items:center;gap:calc(var(--w)*.025);margin-top:calc(var(--w)*.02)}
  .av{flex:none;width:calc(var(--w)*.1);height:calc(var(--w)*.1);border:calc(var(--w)*.006) solid var(--ink);border-radius:50%;display:grid;place-items:center;font:700 calc(var(--w)*.04) Fredoka;background:var(--c)}
  .who b{display:block;font-size:calc(var(--w)*.034);line-height:1.1}
  .who small{display:block;color:#7a5a33;font-weight:600;font-size:calc(var(--w)*.026)}
  .date{margin-left:auto;font:700 calc(var(--w)*.043) Caveat,cursive;color:#7a4a22;transform:rotate(-3deg);text-align:right;line-height:1}
  .seal{flex:none;width:calc(var(--w)*.12);height:calc(var(--w)*.12);border-radius:50% 46% 52% 48%;display:grid;place-items:center;text-align:center;line-height:1;color:#ffe9b0;font-weight:700;font-size:calc(var(--w)*.027);background:radial-gradient(circle at 35% 30%,#d4524b,#8c1f1d 70%);box-shadow:0 calc(var(--w)*.008) calc(var(--w)*.012) rgba(0,0,0,.35),inset 0 0 0 calc(var(--w)*.006) rgba(255,255,255,.18);transform:rotate(8deg)}
  .seal b{display:block;font:400 calc(var(--w)*.045) Chewy}
  .react{display:flex;gap:calc(var(--w)*.02);margin-top:calc(var(--w)*.025)}
  .stamp{flex:1;display:flex;align-items:center;justify-content:center;gap:calc(var(--w)*.012);padding:calc(var(--w)*.013) 0;border:calc(var(--w)*.006) dashed #8a5a2a;border-radius:calc(var(--w)*.02);background:transparent;font-weight:700;font-size:calc(var(--w)*.029);color:#6a4a28;transition:transform .15s}
  .stamp:hover{transform:translateY(-1px);background:rgba(255,229,138,.5)}
  .stamp.on{border-style:solid;border-color:var(--ink);background:#ffe58a;color:var(--ink);transform:rotate(-2deg)}
  .stamp.pop{animation:pop .45s cubic-bezier(.3,1.7,.5,1)}
  @keyframes pop{0%{transform:scale(1.6) rotate(-12deg);opacity:.2}100%{transform:rotate(-2deg)}}
  .stamp.mini{padding:calc(var(--w)*.007) calc(var(--w)*.011);flex:none;font-size:calc(var(--w)*.026);border-width:calc(var(--w)*.004)}
  /* the quotes page */
  .qs{flex:1;display:flex;flex-direction:column;justify-content:space-evenly;gap:calc(var(--w)*.02)}
  .qs .q{position:relative;padding-left:calc(var(--w)*.08)}
  .qs .q+.q{border-top:calc(var(--w)*.004) dotted #a8741c;padding-top:calc(var(--w)*.025)}
  .qs .q::before{content:"“";position:absolute;left:0;top:calc(var(--w)*-.02);font:400 calc(var(--w)*.16)/1 Chewy;color:#e5b44c;opacity:.9}
  .qs .q+.q::before{top:calc(var(--w)*.0)}
  .qt{margin:0;font:italic 600 calc(var(--w)*.041)/1.4 Lora,serif;color:#33261c}
  .qm{display:flex;align-items:center;flex-wrap:wrap;gap:calc(var(--w)*.013);margin-top:calc(var(--w)*.01);font-size:calc(var(--w)*.027);font-weight:700}
  .qm .nm{color:#5a1d22}.qm .ctx{flex-basis:100%;color:#7a5a33;font-weight:500;font-style:italic;font-size:calc(var(--w)*.026)}
  .qm .pts{padding:0 calc(var(--w)*.014);border:calc(var(--w)*.004) solid var(--ink);border-radius:99px;background:#ffe58a;font-size:calc(var(--w)*.026)}
  .qm .stamps{margin-left:auto;display:flex;gap:calc(var(--w)*.008)}
  /* contents */
  .idx{flex:1;display:flex;flex-direction:column;justify-content:flex-start;gap:calc(var(--w)*.012);margin-top:calc(var(--w)*.02)}
  .row{display:flex;align-items:baseline;gap:calc(var(--w)*.012);padding:calc(var(--w)*.012) 0;border:0;background:none;text-align:left;font-size:calc(var(--w)*.031);font-weight:600;color:#33261c;width:100%}
  .row:hover .tx{color:var(--red);text-decoration:underline wavy;text-underline-offset:.2em}
  .row .tx{flex:0 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:66%;font-family:Lora,serif}
  .row .by{font:700 calc(var(--w)*.037) Caveat,cursive;color:#7a4a22;white-space:nowrap}
  .row .dots{flex:1;border-bottom:calc(var(--w)*.005) dotted #a8741c;transform:translateY(-.25em);min-width:calc(var(--w)*.03)}
  .row .pg{font:400 calc(var(--w)*.038) Chewy;color:#5a1d22}
  .empty{margin:auto;text-align:center;font:700 calc(var(--w)*.06) Caveat,cursive;color:#7a4a22}
  .newp{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:calc(var(--w)*.03);text-align:center;background:repeating-linear-gradient(0deg,transparent 0 calc(var(--w)*.078),rgba(120,150,190,.35) calc(var(--w)*.078) calc(var(--w)*.082))}
  .newp .hand{font:700 calc(var(--w)*.075)/1.05 Caveat,cursive;color:#5a1d22;transform:rotate(-2deg)}
  .quill{padding:calc(var(--w)*.025) calc(var(--w)*.06);border:calc(var(--w)*.008) solid var(--ink);border-radius:99px;background:#ffd36e;font-weight:700;font-size:calc(var(--w)*.045);box-shadow:0 calc(var(--w)*.012) 0 var(--ink)}
  .quill:active{transform:translateY(3px);box-shadow:none}
  /* cover */
  .cover{background:
      radial-gradient(ellipse at 30% 20%,rgba(255,255,255,.14),transparent 55%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='140' height='140'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='3'/%3E%3CfeColorMatrix values='0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .35 0'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"),
      linear-gradient(135deg,#7b2a35,#4d1721 70%);
    border-radius:0 calc(var(--w)*.03) calc(var(--w)*.03) 0;box-shadow:inset 0 0 0 calc(var(--w)*.012) #2b0c12,inset calc(var(--w)*.03) 0 calc(var(--w)*.05) rgba(0,0,0,.35);cursor:pointer;display:flex;align-items:center;justify-content:center}
  .book.single .cover{border-radius:calc(var(--w)*.03)}
  .cover .gilt{position:absolute;inset:calc(var(--w)*.05);border:calc(var(--w)*.008) solid var(--gold);border-radius:calc(var(--w)*.02);box-shadow:inset 0 0 0 calc(var(--w)*.012) rgba(0,0,0,.18),0 0 0 calc(var(--w)*.01) rgba(0,0,0,.25)}
  .cover .gilt::after{content:"";position:absolute;inset:calc(var(--w)*.018);border:calc(var(--w)*.003) solid var(--gold);border-radius:calc(var(--w)*.012);opacity:.7}
  .cover .in{position:relative;text-align:center;color:var(--gold);padding:0 calc(var(--w)*.14)}
  .cover .em{width:calc(var(--w)*.34);height:calc(var(--w)*.34);margin:0 auto calc(var(--w)*.05);border:calc(var(--w)*.01) solid var(--gold);border-radius:50%;display:grid;place-items:center;font-size:calc(var(--w)*.15);background:radial-gradient(circle,rgba(0,0,0,.28),transparent 70%);box-shadow:inset 0 0 calc(var(--w)*.04) rgba(0,0,0,.5)}
  .cover h2{margin:0;font:400 calc(var(--w)*.15)/.95 Chewy;letter-spacing:.03em;background:linear-gradient(180deg,#fff0b8,#e5b44c 55%,#a8741c);-webkit-background-clip:text;background-clip:text;color:transparent;filter:drop-shadow(0 calc(var(--w)*.006) 0 rgba(0,0,0,.6))}
  .cover p{margin:calc(var(--w)*.03) 0 0;font:600 calc(var(--w)*.04) Lora,serif;font-style:italic;color:#f1d28b}
  .cover .open{position:absolute;bottom:calc(var(--w)*.09);left:0;right:0;text-align:center;font:700 calc(var(--w)*.05) Caveat,cursive;color:#ffe9b0;animation:bob 1.6s ease-in-out infinite}
  @keyframes bob{50%{transform:translateY(calc(var(--w)*.015))}}
  .cover .corner{position:absolute;width:calc(var(--w)*.1);height:calc(var(--w)*.1);background:linear-gradient(135deg,#f6d37c,#a8741c);}
  .cover .corner.a{top:calc(var(--w)*.025);right:calc(var(--w)*.025);clip-path:polygon(0 0,100% 0,100% 100%)}
  .cover .corner.b{bottom:calc(var(--w)*.025);right:calc(var(--w)*.025);clip-path:polygon(100% 0,100% 100%,0 100%)}
  .cover .corner.c{top:calc(var(--w)*.025);left:calc(var(--w)*.06);clip-path:polygon(0 0,100% 0,0 100%)}
  .cover .corner.d{bottom:calc(var(--w)*.025);left:calc(var(--w)*.06);clip-path:polygon(0 0,0 100%,100% 100%)}
  .ribbon{position:absolute;right:calc(var(--w)*.14);bottom:calc(var(--w)*-.07);width:calc(var(--w)*.06);height:calc(var(--w)*.2);background:linear-gradient(90deg,#8e1e1e,#c4413b,#8e1e1e);clip-path:polygon(0 0,100% 0,100% 100%,50% 82%,0 100%);box-shadow:0 .5cqw .5cqw rgba(0,0,0,.4)}
  .blankp{background:#f3e3bd}

  /* ---------- controls ---------- */
  .ctrl{display:flex;align-items:center;justify-content:center;gap:16px;margin-top:6px}
  .arrow{width:52px;height:52px;border:3px solid var(--ink);border-radius:50%;background:#ffd36e;font-size:24px;font-weight:700;box-shadow:0 4px 0 var(--ink);line-height:1}
  .arrow:active{transform:translateY(3px);box-shadow:0 1px 0 var(--ink)}
  .arrow[disabled]{opacity:.35;pointer-events:none}
  .prog{min-width:170px;text-align:center;padding:6px 14px;border:3px solid var(--ink);border-radius:99px;background:#fff6dc;font-weight:700;font-size:14px}
  .hint{margin:12px 0 0;text-align:center;font:700 20px Caveat,cursive;color:#f3dcae}
  .fab{position:fixed;right:18px;bottom:18px;z-index:50;padding:12px 20px;border:3px solid var(--ink);border-radius:99px;background:#ffd36e;font-weight:700;font-size:16px;box-shadow:0 5px 0 var(--ink)}
  .fab:active{transform:translateY(3px);box-shadow:0 2px 0 var(--ink)}
  .hit{position:absolute;bottom:0;width:13%;height:16%;z-index:3000;border:0;background:none;padding:0}
  .hit.r{right:0}.hit.l{left:0}
  .hit::after{content:"";position:absolute;bottom:0;width:0;height:0;transition:.25s}
  .hit.r::after{right:0;border-left:0 solid transparent;border-top:0 solid transparent;background:linear-gradient(315deg,#cfae72 50%,#fff8ef 50%)}
  .hit.l::after{left:0;background:linear-gradient(45deg,#cfae72 50%,#fff8ef 50%)}
  .hit:hover::after{width:62%;height:62%;box-shadow:-2px -2px 6px rgba(0,0,0,.25)}
  .hit.l:hover::after{box-shadow:2px -2px 6px rgba(0,0,0,.25)}
  .book.closed .hit.l,.book.single .hit.l{display:none}
  .book.single .hit.l{display:block}
  .book.single.closed .hit.l{display:none}

  @media (max-width:760px){.prog{min-width:0}.fab{right:12px;bottom:12px;width:54px;height:54px;padding:0;font-size:0}.fab::before{content:"✒️";font-size:26px}
    .tabs{flex-wrap:nowrap;overflow-x:auto;justify-content:flex-start;padding:0 2px 6px;scrollbar-width:none}.tab{flex:none}.note{font-size:11px}}
  /* ================= the buttons in book style: leather, gilt and parchment ================= */
  .fab,.arrow{border:0;color:var(--gold);background:
      radial-gradient(ellipse at 30% 15%,rgba(255,255,255,.16),transparent 60%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='120' height='120'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='3'/%3E%3CfeColorMatrix values='0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .35 0'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"),
      linear-gradient(135deg,#7b2a35,#4d1721 75%);
    box-shadow:0 5px 12px rgba(0,0,0,.55),inset 0 0 0 2px #2b0c12,inset 0 0 0 4px rgba(229,180,76,.85),inset 0 0 0 5px rgba(0,0,0,.35);transition:transform .15s,filter .2s}
  .fab{display:flex;align-items:center;gap:10px;padding:12px 24px 12px 18px;border-radius:12px 7px 7px 12px;font:400 19px/1 Chewy,cursive;letter-spacing:.02em}
  .fab::before{content:none}
  .fab .qi{font-size:24px;filter:drop-shadow(0 2px 0 rgba(0,0,0,.5))}
  .fab .qt2{background:linear-gradient(180deg,#fff0b8,#e5b44c 60%,#a8741c);-webkit-background-clip:text;background-clip:text;color:transparent;filter:drop-shadow(0 1.5px 0 rgba(0,0,0,.6))}
  .fab::after{content:"";position:absolute;left:-7px;top:50%;width:7px;height:56%;transform:translateY(-50%);border-radius:3px 0 0 3px;background:repeating-linear-gradient(0deg,#e8d6ab 0 2px,#c9b283 2px 4px);box-shadow:inset 0 0 0 1px rgba(0,0,0,.3)}
  .fab:hover,.arrow:hover{filter:brightness(1.18);transform:translateY(-2px)}
  .fab:active,.arrow:active{transform:translateY(2px);filter:brightness(.95)}
  .arrow{width:54px;height:54px;border-radius:50%;font:400 32px/1 Chewy,cursive;padding:0 0 4px;color:#f6d37c;text-shadow:0 2px 0 rgba(0,0,0,.6);box-shadow:0 5px 12px rgba(0,0,0,.55),inset 0 0 0 2px #2b0c12,inset 0 0 0 4px rgba(229,180,76,.85),inset 0 0 0 5px rgba(0,0,0,.35)}
  .prog{border:0;border-radius:6px;padding:8px 18px;font:700 22px/1 Caveat,cursive;color:#5a1d22;background:linear-gradient(180deg,#fbf1d9,#efdcb4);box-shadow:0 4px 10px rgba(0,0,0,.45),inset 0 0 0 2px rgba(168,116,28,.7),inset 0 0 0 4px rgba(255,255,255,.35)}
  .quill{border:0;border-radius:99px;padding:calc(var(--w)*.026) calc(var(--w)*.065);font:400 calc(var(--w)*.05)/1 Chewy,cursive;letter-spacing:.02em;color:#ffe9b0;text-shadow:0 calc(var(--w)*.005) 0 rgba(0,0,0,.55);
    background:radial-gradient(circle at 32% 25%,#d9564f,#8c1f1d 70%);
    box-shadow:0 calc(var(--w)*.012) calc(var(--w)*.02) rgba(0,0,0,.4),inset 0 0 0 calc(var(--w)*.007) rgba(255,255,255,.18),inset 0 0 0 calc(var(--w)*.014) rgba(94,31,42,.55);transition:transform .15s,filter .2s}
  .quill:hover{filter:brightness(1.12);transform:translateY(-2px) rotate(-1deg)}
  .quill:active{transform:translateY(2px)}

  /* the form: a loose sheet of paper in a leather frame */
  @media (max-width:760px){.fab{right:12px;bottom:12px;width:58px;height:58px;padding:0;justify-content:center;border-radius:50%}.fab .qt2{display:none}.fab::after{display:none}.fab .qi{font-size:28px}}
  /* the "Nieuw verhaal" button in gold */
  .fab{color:#4d1721;background:
      radial-gradient(ellipse at 28% 12%,rgba(255,255,255,.55),transparent 55%),
      url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='120' height='120'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='3'/%3E%3CfeColorMatrix values='0 0 0 0 .3 0 0 0 0 .2 0 0 0 0 0 0 0 0 .18 0'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"),
      linear-gradient(160deg,#fff0b8 0%,#f0c458 38%,#d9a032 62%,#b8801f 100%);
    box-shadow:0 5px 12px rgba(0,0,0,.55),inset 0 0 0 2px #7a4f0e,inset 0 0 0 4px rgba(255,248,214,.75),inset 0 0 0 5px rgba(122,79,14,.55)}
  .fab .qt2{background:linear-gradient(180deg,#6b2330,#4d1721 70%);-webkit-background-clip:text;background-clip:text;color:transparent;filter:drop-shadow(0 1.5px 0 rgba(255,244,196,.75))}
  .fab .qi{filter:drop-shadow(0 1.5px 0 rgba(255,244,196,.7))}
  .fab::after{background:repeating-linear-gradient(0deg,#f6ead0 0 2px,#d9c395 2px 4px)}
  .fab:hover{filter:brightness(1.07) saturate(1.1);box-shadow:0 6px 16px rgba(0,0,0,.55),0 0 18px rgba(255,214,120,.6),inset 0 0 0 2px #7a4f0e,inset 0 0 0 4px rgba(255,248,214,.75),inset 0 0 0 5px rgba(122,79,14,.55)}

  /* ---------- in the app ---------- */
  .book{width:min(100%,1040px,calc((100vh - 330px)*1.5))}
  .book.single{width:min(100%,470px,calc((100vh - 330px)*.75))}
  .nwb{display:inline-block;margin-left:calc(var(--w)*.012);padding:0 calc(var(--w)*.014);border-radius:99px;background:var(--red);color:#fff3c9;font:700 calc(var(--w)*.022) Fredoka,sans-serif;vertical-align:middle;transform:rotate(-4deg)}
  .nwb.big{position:absolute;top:calc(var(--w)*.075);right:calc(var(--w)*.2);margin:0;padding:calc(var(--w)*.004) calc(var(--w)*.02);font-size:calc(var(--w)*.03);transform:rotate(7deg);box-shadow:0 calc(var(--w)*.006) 0 rgba(0,0,0,.25)}
  .qtools{display:flex;gap:calc(var(--w)*.008)}
  .qtools button{width:calc(var(--w)*.05);height:calc(var(--w)*.05);padding:0;border:calc(var(--w)*.004) solid var(--ink);border-radius:50%;background:#fff8ef;font-size:calc(var(--w)*.024);line-height:1;opacity:.55}
  .qtools button:hover{opacity:1;background:#ffe58a}
  .ph{position:relative}
  @media (max-width:720px){.fab{bottom:104px}}
  @media (prefers-reduced-motion:reduce){.leaf,.book{transition-duration:.01s!important}.cover .open{animation:none}}
`;

const REACT = [['funny', '😂'], ['savage', '🔥'], ['facepalm', '🤦']];
const MONTHS = ['januari', 'februari', 'maart', 'april', 'mei', 'juni', 'juli', 'augustus', 'september', 'oktober', 'november', 'december'];
const PAL = ['#ffd1e3', '#bfe3ff', '#b9f2d9', '#ffd6b8', '#ddd0ff', '#fff0a8', '#cfeab0', '#f6c9ff'];
const esc = s => String(s == null ? '' : s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const nice = d => { const [y, m, dd] = String(d).split('-'); return `${+dd} ${MONTHS[m - 1] || ''} ${y}`; };
const colOf = n => { let h = 0; for (const c of String(n || '?')) h = (h * 31 + c.charCodeAt(0)) >>> 0; return PAL[h % PAL.length]; };
const ROWS = 9;

let wrap = null, root = null, book = null;
let items = [], H = {}, sig = '', built = false, knownIds = null;
let filter = 'all', mode = '', pages = [], leaves = [], cur = 0, L = 1, pageOf = {};
let sx = null, timers = [];

const $ = id => root.getElementById(id);
const modeNow = () => ($('stage').clientWidth || innerWidth) < 760 ? 'single' : 'double';
const signature = list => JSON.stringify(list.map(i => [i.id, i.kind, i.title, i.text, i.context, i.person, i.unit, i.date, i.points, i.r, i.mine]));

/* ---------- the shell, made once ---------- */
function ensureWrap(){
  if (wrap) return;
  wrap = document.createElement('div');
  wrap.className = 'lorebook-host';
  root = wrap.attachShadow({ mode: 'open' });
  root.innerHTML = `<style>${CSS}</style>
    <div class="table">
      <div class="tabs" id="tabs"></div>
      <div class="stage" id="stage"><div class="book closed" id="book"></div></div>
      <div class="ctrl"><button class="arrow" id="prev" aria-label="Vorige pagina">‹</button><div class="prog" id="prog"></div><button class="arrow" id="next" aria-label="Volgende pagina">›</button></div>
      <p class="hint" id="hint"></p>
    </div>
    <button class="fab" id="fab"><span class="qi">✒️</span><span class="qt2">Nieuw verhaal</span></button>`;
  book = $('book');
  root.addEventListener('click', onClick);
  book.addEventListener('pointerdown', e => { sx = e.clientX; });
  book.addEventListener('pointerup', e => { if (sx == null) return; const dx = e.clientX - sx; sx = null; if (Math.abs(dx) > 70) go(dx < 0 ? 1 : -1); });
  addEventListener('keydown', e => {
    if (!wrap.isConnected) return;
    const modal = document.getElementById('modal-root');
    if (modal && modal.children.length) return;
    const tag = ((e.target && e.target.tagName) || '').toLowerCase();
    if (tag === 'input' || tag === 'textarea' || tag === 'select' || (e.target && e.target.isContentEditable)) return;
    if (e.key === 'ArrowRight') go(1);
    if (e.key === 'ArrowLeft') go(-1);
  });
  addEventListener('resize', () => {
    if (!wrap.isConnected || !built) return;
    const m = modeNow();
    if (m === mode) return size();
    const p = cur === 0 ? -1 : mode === 'double' ? 2 * cur - 1 : cur - 1;      // the page you are reading, in the new layout
    build(p < 0 ? 0 : m === 'double' ? Math.floor(p / 2) + 1 : p + 1);
  });
}

/* ---------- pages: an anecdote is a page (or more), quotes go three on a page, newest first ---------- */
const shown = () => items.filter(i => filter === 'all' || filter === i.kind || filter === i.person)
  .sort((a, b) => b.date.localeCompare(a.date) || String(b.id).localeCompare(String(a.id)));
/* a long story runs on to the next page: about 520 characters under the title, about 900 on a page of its own */
function cut(text){
  const sentences = text.match(/[^.!?]+[.!?]+["')\]]*\s*|[^.!?]+$/g) || [text], parts = []; let c = '';
  sentences.forEach(sn => { const cap = parts.length ? 900 : 520; if (c && (c + sn).length > cap){ parts.push(c.trim()); c = ''; } c += sn; });
  if (c.trim()) parts.push(c.trim());
  return parts.length ? parts : [text];
}
function layout(){
  const list = shown(), stories = []; let q = [];
  const flush = () => { if (q.length){ stories.push({ type: 'quotes', items: q }); q = []; } };
  list.forEach(i => {
    if (i.kind === 'anecdote'){ flush(); const parts = cut(i.text); parts.forEach((t, k) => stories.push({ type: 'story', item: i, part: k, parts: parts.length, text: t })); }
    else { q.push(i); if (q.length === 3) flush(); }
  });
  flush();
  const idx = Math.max(1, Math.ceil(list.length / ROWS)), out = [];
  for (let k = 0; k < idx; k++) out.push({ type: 'index', k, rows: list.slice(k * ROWS, (k + 1) * ROWS) });
  pageOf = {};
  stories.forEach(s => { out.push(s); (s.items || [s.item]).forEach(i => { if (!s.part) pageOf[i.id] = out.length - 1; }); });
  out.push({ type: 'new' });
  pages = out;
}

/* ---------- the faces ---------- */
const avatar = n => `<span class="av" style="--c:${colOf(n)}">${esc((n || '?')[0])}</span>`;
function stamps(i, mini){
  return REACT.map(([k, e]) => `<button class="stamp ${mini ? 'mini' : ''} ${i.mine[k] ? 'on' : ''}" data-act="react" data-id="${esc(i.id)}" data-r="${k}" title="${k}">${e} <span>${i.r[k]}</span></button>`).join('');
}
const tools = i => `<span class="tools"><button data-act="edit" data-id="${esc(i.id)}" title="Bewerken">✏️</button><button data-act="del" data-id="${esc(i.id)}" title="Verwijderen">🗑️</button></span>`;
function pageHtml(n, side){
  const p = pages[n];
  if (!p) return `<div class="page blankp ${side}"></div>`;
  const no = `<span class="pno">${n + 1}</span>`;
  let h = '';
  if (p.type === 'index'){
    h = `<div class="ph"><span class="kind" style="background:#ffd36e">📑 Inhoud</span></div>
      <h3 class="title">${p.k ? 'Inhoud, vervolg' : 'Wat er zoal gebeurde'}</h3><div class="orn">❦</div>
      <div class="idx">${p.rows.length ? p.rows.map(i => `<button class="row" data-act="jump" data-id="${esc(i.id)}"><span>${i.kind === 'quote' ? '💬' : '📖'}</span><span class="tx">${esc(i.kind === 'quote' ? '“' + i.text.slice(0, 34) + (i.text.length > 34 ? '…' : '') + '”' : i.title)}</span>${i.isNew ? '<span class="nwb">nieuw</span>' : ''}<span class="by">${esc(i.person)}</span><span class="dots"></span><span class="pg">${pageOf[i.id] + 1}</span></button>`).join('') : '<div class="empty">Hier staat nog niets.<br>Schrijf het eerste verhaal!</div>'}</div>`;
  } else if (p.type === 'story'){
    const i = p.item, first = !p.part, last = p.part === p.parts - 1;
    h = `<div class="ph"><span class="kind">📖 Anekdote${first ? '' : ' · vervolg'}${i.bonus && first ? ' · ⭐' : ''}</span>${first ? tools(i) : ''}</div>
      ${first && i.isNew ? '<span class="nwb big">nieuw</span>' : ''}
      <h3 class="title ${first ? '' : 'small'}">${esc(i.title)}</h3><div class="orn">❦</div>
      <p class="body ${first ? 'drop' : ''}">${esc(p.text)}</p>
      ${last ? `<div class="foot">${avatar(i.person)}<div class="who"><b>${esc(i.person)}</b><small>${esc(i.unit)}</small></div><div class="date">${nice(i.date)}</div><div class="seal"><span>✨<b>${i.points}</b>punten</span></div></div>
      <div class="react">${stamps(i)}</div>` : `<div class="more">het verhaal gaat verder op de volgende bladzijde ➜</div>`}`;
  } else if (p.type === 'quotes'){
    h = `<div class="ph"><span class="kind q">💬 Quotes</span></div>
      <div class="qs">${p.items.map(i => `<div class="q"><p class="qt">${esc(i.text)}</p><div class="qm"><span class="nm">— ${esc(i.person)}${i.isNew ? '<span class="nwb">nieuw</span>' : ''}</span><span>${i.unit ? esc(i.unit) + ' · ' : ''}${nice(i.date)}</span><span class="pts">✨ ${i.points}</span><span class="stamps">${stamps(i, true)}</span><span class="qtools"><button data-act="edit" data-id="${esc(i.id)}" title="Bewerken">✏️</button><button data-act="del" data-id="${esc(i.id)}" title="Verwijderen">🗑️</button></span>${i.context ? `<span class="ctx">${esc(i.context)}</span>` : ''}</div></div>`).join('')}</div>`;
  } else {
    h = `<div class="newp"><div class="hand">Een lege pagina…<br>wat is er gebeurd?</div><button class="quill" data-act="new">✒️ Schrijf een nieuw verhaal</button></div>`;
  }
  return `<div class="page ${side}">${h}${p.type === 'new' ? '' : no}</div>`;
}
const coverHtml = () => `<div class="page cover" data-act="open"><div class="gilt"></div><span class="corner a"></span><span class="corner b"></span><span class="corner c"></span><span class="corner d"></span><div class="in"><div class="em">📖</div><h2>OFFICE<br>LORE</h2><p>De Kroniek van het kantoor</p></div><div class="open">Tik om te openen ›</div><span class="ribbon"></span></div>`;

/* ---------- build + flip ---------- */
function build(keep){
  timers.forEach(clearTimeout); timers = [];
  mode = modeNow();
  book.classList.toggle('single', mode === 'single');
  layout();
  L = mode === 'double' ? Math.ceil((pages.length + 1) / 2) : pages.length + 1;
  cur = Math.max(0, Math.min(keep == null ? cur : keep, mode === 'double' && pages[2 * (L - 1)] ? L : L - 1));
  book.innerHTML = '<div class="block l"></div><div class="block r"></div>';
  leaves = [];
  for (let j = 0; j < L; j++){
    const lf = document.createElement('div'); lf.className = 'leaf';
    const front = j === 0 ? coverHtml() : pageHtml(mode === 'double' ? 2 * j - 1 : j - 1, 'right');
    const back = mode === 'double' ? pageHtml(2 * j, 'left') : '<div class="page blankp left"></div>';
    lf.innerHTML = `<div class="face front">${front}</div><div class="face back">${back}</div>`;
    book.appendChild(lf); leaves.push(lf);
  }
  book.insertAdjacentHTML('beforeend', '<button class="hit l" data-go="-1" aria-label="Vorige pagina"></button><button class="hit r" data-go="1" aria-label="Volgende pagina"></button>');
  book.classList.add('nofx');
  leaves.forEach((lf, j) => { lf.classList.toggle('flipped', j < cur); lf.style.zIndex = j < cur ? j : L - j; });
  built = true;
  state(); requestAnimationFrame(() => requestAnimationFrame(() => book.classList.remove('nofx')));
  size();
}
/* in the double view the last leaf may have a page on its back: turning it leaves that page alone on the left */
const maxCur = () => mode === 'double' && pages[2 * (L - 1)] ? L : L - 1;
function size(){ book.style.setProperty('--w', (mode === 'double' ? book.clientWidth / 2 : book.clientWidth) + 'px'); }
function state(){
  book.classList.toggle('closed', cur === 0);
  book.classList.toggle('ended', mode === 'double' && cur === L);
  $('prev').disabled = cur === 0; $('next').disabled = cur >= maxCur();
  const N = pages.length;
  $('prog').textContent = cur === 0 ? 'Kaft' : mode === 'double' ? (cur === L ? `blz ${N} van ${N}` : `blz ${2 * cur - 1}${pages[2 * cur - 1] ? ' – ' + Math.min(2 * cur, N) : ''} van ${N}`) : `blz ${cur} van ${N}`;
  $('hint').textContent = cur === 0 ? 'Tik op de kaft om het boek te openen' : 'Pijltjestoetsen, een veeg of een tik op de hoek om te bladeren';
}
function go(d){
  const n = cur + d; if (n < 0 || n > maxCur()) return;
  const lf = leaves[d > 0 ? cur : n];
  lf.classList.add('turn'); lf.style.zIndex = 1000;
  lf.classList.toggle('flipped', d > 0);
  cur = n; state();
  timers.push(setTimeout(() => { lf.classList.remove('turn'); lf.style.zIndex = lf.classList.contains('flipped') ? leaves.indexOf(lf) : L - leaves.indexOf(lf); }, 1000));
}
function goto(pageIdx){                                    // a quick run of turns to the spread of a page
  if (pageIdx == null) return;
  const target = mode === 'double' ? Math.floor(pageIdx / 2) + 1 : pageIdx + 1;
  const step = () => { if (cur === target) return; go(target > cur ? 1 : -1); timers.push(setTimeout(step, 140)); };
  step();
}

/* ---------- the bookmarks ---------- */
function tabs(){
  const people = [...new Set(items.map(i => i.person))].filter(Boolean);
  const t = [['all', 'Alles', '#f7ecd2', items.length], ['quote', '💬 Quotes', '#ffe58a', items.filter(i => i.kind === 'quote').length], ['anecdote', '📖 Anekdotes', '#ddd0ff', items.filter(i => i.kind === 'anecdote').length],
    ...people.map(p => [p, p, colOf(p), items.filter(i => i.person === p).length])];
  $('tabs').innerHTML = t.map(([k, l, c, n]) => `<button class="tab ${filter === k ? 'on' : ''}" style="--c:${c}" data-tab="${esc(k)}">${esc(l)}<small>${n}</small></button>`).join('');
}

/* ---------- events ---------- */
function onClick(e){
  const t = e.target.closest('[data-tab],[data-go],[data-act],#prev,#next,#fab'); if (!t) return;
  if (t.dataset.tab != null){ filter = t.dataset.tab; tabs(); build(Math.max(cur, 1)); return; }
  if (t.dataset.go) return go(+t.dataset.go);
  if (t.id === 'prev') return go(-1);
  if (t.id === 'next') return go(1);
  if (t.id === 'fab') return H.add && H.add('quote');
  const a = t.dataset.act, id = t.dataset.id, item = items.find(i => String(i.id) === id);
  if (a === 'open') go(1);
  if (a === 'jump') goto(pageOf[item && item.id]);
  if (a === 'new') H.add && H.add('quote');
  if (!item) return;
  if (a === 'edit') H.edit && H.edit(item.kind, item.id);
  if (a === 'del') H.del && H.del(item.kind, item.id);
  if (a === 'react'){
    const k = t.dataset.r; item.mine[k] = !item.mine[k]; item.r[k] += item.mine[k] ? 1 : -1;
    root.querySelectorAll(`[data-act=react][data-id="${CSS_escape(id)}"][data-r=${k}]`).forEach(b => { b.classList.toggle('on', !!item.mine[k]); b.querySelector('span').textContent = item.r[k]; if (item.mine[k]){ b.classList.remove('pop'); void b.offsetWidth; b.classList.add('pop'); } });
    sig = signature(items);
    H.react && H.react(item.kind, item.id, k);
  }
}
const CSS_escape = s => String(s).replace(/["\\]/g, '\\$&');

/* ---------- called by the app after every render of the Lore page ----------
   opts.fresh: you just arrived on the page (the book starts closed again); opts.openId: open the book at that story */
function mount(placeholder, list, handlers, opts){
  opts = opts || {};
  ensureWrap();
  H = handlers || {};
  placeholder.appendChild(wrap);
  const nsig = signature(list);
  const added = knownIds && !opts.fresh ? list.filter(i => !knownIds.has(i.id) && i.mineAuthored).map(i => i.id) : [];
  knownIds = new Set(list.map(i => i.id));
  items = list;
  if (opts.fresh){ filter = 'all'; cur = 0; }
  if (opts.fresh || !built || nsig !== sig || modeNow() !== mode){ sig = nsig; tabs(); build(opts.fresh ? 0 : cur); }
  else size();
  if (opts.openId != null){ const id = opts.openId; timers.push(setTimeout(() => goto(pageOf[id]), 650)); }
  else if (added.length) timers.push(setTimeout(() => goto(pageOf[added[0]]), 350));
}

window.LoreBook = { mount, goto: id => goto(pageOf[id]) };
})();
