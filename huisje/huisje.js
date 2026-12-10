/* 🏠 MIJN HUISJE: a house with five rooms instead of the one-room Hoekje.
   Loaded after the app's own script; it uses the app's data and helpers (APP_DATA, STATE, ROOM_STATE, sb, ...).
   What somebody arranges is kept in room_profiles.loadout.house; the old keys (wall, win, stuff) stay untouched.
   Quest finds live in public.user_house_items (migration 0107). Art: huisje/art/. */
window.Huisje = (() => {
'use strict';
/* the three low bookshelves (r-rek1-3) have their own art: empty, and 'v' = filled with books, which they show as soon as you have post */
const REK_ART = { 'r-rek1': 'r-boek1', 'r-rek2': 'r-boek2', 'r-rek3': 'r-boek3', 'r-rek1v': 'r-boek1v', 'r-rek2v': 'r-boek2v', 'r-rek3v': 'r-boek3v' };
const ART = name => `huisje/art/${REK_ART[name] || name}.webp?v=1`;
const ROOMS = {
  slaapkamer: { icon: '🛏️', name: 'Slaapkamer' }, bureau: { icon: '🖥️', name: 'Bureau' }, living: { icon: '🛋️', name: 'Living' },
  eetkamer: { icon: '🍽️', name: 'Eetkamer' }, keuken: { icon: '🍳', name: 'Keuken' },
};
const FLOOR_SHADE = 'linear-gradient(180deg,rgba(40,18,2,.42),rgba(40,18,2,0) 38%,rgba(255,235,200,.08))';
const FLOORS = [
  { id: 'eik', name: '✨ Honingeik', minLevel: 1, css: FLOOR_SHADE + ",url('huisje/art/vloer-eik.webp?v=1') 0 0/42.00cqw 24.00cqw" },
  { id: 'licht', name: '✨ Licht berken', minLevel: 1, css: FLOOR_SHADE + ",url('huisje/art/vloer-berk.webp?v=1') 0 0/42.00cqw 19.98cqw" },
  { id: 'donker', name: '✨ Donker notelaar', minLevel: 3, css: FLOOR_SHADE + ",url('huisje/art/vloer-walnoot.webp?v=1') 0 0/42.00cqw 24.00cqw" },
  { id: 'tapijt-rood', name: '🧶 Tapijt rood', minLevel: 5, css: FLOOR_SHADE + ",url('huisje/art/vloer-tapijt-rood.webp?v=1') 0 0/24cqw 13.7cqw" },
  { id: 'tapijt-beige', name: '🧶 Tapijt beige', minLevel: 5, css: FLOOR_SHADE + ",url('huisje/art/vloer-tapijt-beige.webp?v=1') 0 0/24cqw 13.7cqw" },
  { id: 'tapijt-bruin', name: '🧶 Tapijt lichtbruin', minLevel: 5, css: FLOOR_SHADE + ",url('huisje/art/vloer-tapijt-bruin.webp?v=1') 0 0/24cqw 13.7cqw" },
  { id: 'tapijt-groen', name: '🧶 Tapijt groen', minLevel: 5, css: FLOOR_SHADE + ",url('huisje/art/vloer-tapijt-groen.webp?v=1') 0 0/24cqw 13.7cqw" },
  { id: 'tapijt-blauw', name: '🧶 Tapijt blauw', minLevel: 5, css: FLOOR_SHADE + ",url('huisje/art/vloer-tapijt-blauw.webp?v=1') 0 0/24cqw 13.7cqw" },
  { id: 'portugees', name: '✨ Portugese tegels', minLevel: 14, css: FLOOR_SHADE + ",url('huisje/art/vloer-portugees.webp?v=1') 0 0/15cqw 8.6cqw" },
  { id: 'blokparket', name: '✨ Warm blokparket', minLevel: 1, drop: true, css: FLOOR_SHADE + ",url('huisje/art/vloer-blokparket.webp?v=1') 0 0/42.00cqw 23.90cqw" },
  { id: 'gerookte-eik', name: '✨ Gerookte eik', minLevel: 1, drop: true, css: FLOOR_SHADE + ",url('huisje/art/vloer-gerookte-eik.webp?v=1') 0 0/42.00cqw 23.96cqw" },
  { id: 'tegel', name: '✨ Dambordtegels', minLevel: 7, css: FLOOR_SHADE + ",url('huisje/art/vloer-dambord.webp?v=1') 0 0/14cqw 8cqw" },
  { id: 'terracotta', name: '✨ Terracotta', minLevel: 9, css: FLOOR_SHADE + ",url('huisje/art/vloer-terracotta.webp?v=1') 0 0/21cqw 12cqw" },
  { id: 'visgraat', name: '✨ Visgraat notelaar', minLevel: 12, css: FLOOR_SHADE + ",url('huisje/art/vloer-visgraat.webp?v=1') 0 0/41.43cqw 24.00cqw" },
  { id: 'steen', name: '✨ Leisteen', minLevel: 18, css: FLOOR_SHADE + ",url('huisje/art/vloer-leisteen.webp?v=1') 0 0/42cqw 24cqw" },
  { id: 'marmer', name: '✨ Wit marmer', minLevel: 22, css: FLOOR_SHADE + ",url('huisje/art/vloer-marmer.webp?v=1') 0 0/27cqw 15.4cqw" },
];
const KITCHEN = [   // id, naam, level, breedte in %, startplaats [x, onderkant]
  { id: 'k-fornuis', name: 'Antiek fornuis', level: 1, w: 18, at: [23, 77] },
  { id: 'k-tafel', name: 'Houten keukentafel', level: 2, w: 31, at: [58, 95] },
  { id: 'k-koelkast', name: 'Antieke koelkast', level: 3, w: 17, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 'k-aanrecht', name: 'Aanrecht', level: 4, w: 34, at: [44, 76] },
  { id: 'k-stoel', name: 'Keukenstoel', level: 2, w: 11, at: [46, 90], max: 4 },
  { id: 'm-fornuis', name: 'Modern fornuis', level: 7, w: 18, at: [23, 77] },
  { id: 'm-tafel', name: 'Moderne tafel', level: 9, w: 31, at: [58, 95] },
  { id: 'm-stoel', name: 'Saliegroene stoel', level: 12, w: 11.5, at: [46, 90], max: 4 },
  { id: 'm-aanrecht', name: 'Modern aanrecht', level: 13, w: 34, at: [44, 76] },
  { id: 'm-stoel2', name: 'Crèmekleurige stoel', level: 15, w: 11.5, at: [70, 90], max: 4 },
  { id: 'm-koelkast', name: 'Moderne koelkast', level: 17, w: 18, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 'i-fornuis', name: 'Industrieel fornuis', level: 21, w: 18, at: [23, 77] },
  { id: 'i-tafel', name: 'Industriële tafel', level: 23, w: 31, at: [58, 95] },
  { id: 'i-stoel', name: 'Cognac stoel', level: 25, w: 11.5, at: [46, 90], max: 4 },
  { id: 'i-aanrecht', name: 'Industrieel aanrecht', level: 27, w: 34, at: [44, 76] },
  { id: 'i-stoel2', name: 'Grijze stoel', level: 29, w: 11.5, at: [70, 90], max: 4 },
  { id: 'i-koelkast', name: 'Stalen koelkast', level: 32, w: 18, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 's-fornuis', name: 'Scandinavisch fornuis', level: 8, w: 18, at: [23, 77] },
  { id: 's-tafel', name: 'Berkentafel', level: 10, w: 31, at: [58, 95] },
  { id: 's-stoel', name: 'Stoel met crème zitting', level: 16, w: 11, at: [46, 90], max: 4 },
  { id: 's-aanrecht', name: 'Scandinavisch aanrecht', level: 22, w: 30, at: [44, 76] },
  { id: 's-stoel2', name: 'Stoel met blauwe zitting', level: 24, w: 11, at: [70, 90], max: 4 },
  { id: 's-koelkast', name: 'Blauwgrijze koelkast', level: 26, w: 15, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 'b-fornuis', name: 'Botanisch fornuis', level: 28, w: 18, at: [23, 77] },
  { id: 'b-tafel', name: 'Lichte eiken tafel', level: 31, w: 31, at: [58, 95] },
  { id: 'b-stoel', name: 'Groene rotanstoel', level: 34, w: 11, at: [46, 90], max: 4 },
  { id: 'b-aanrecht', name: 'Botanisch aanrecht', level: 35, w: 30, at: [44, 76] },
  { id: 'b-stoel2', name: 'Gele schelpstoel', level: 37, w: 11, at: [70, 90], max: 4 },
  { id: 'b-koelkast', name: 'Olijftak-koelkast', level: 39, w: 15, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 'l-fornuis', name: 'Landelijk fornuis', level: 1, drop: true, w: 18, at: [23, 77] },
  { id: 'l-tafel', name: 'Landelijke tafel', level: 1, drop: true, w: 31, at: [58, 95] },
  { id: 'l-stoel', name: 'Linnen stoel', level: 1, drop: true, w: 11, at: [46, 90], max: 4 },
  { id: 'l-aanrecht', name: 'Landelijk aanrecht', level: 1, drop: true, w: 30, at: [44, 76] },
  { id: 'l-stoel2', name: 'Terracotta stoel', level: 1, drop: true, w: 11, at: [70, 90], max: 4 },
  { id: 'l-koelkast', name: 'Landelijke koelkast', level: 1, drop: true, w: 15, at: [90, 78], msg: 'De koelkast brengt je naar de bieren in de Taproom', label: 'Koelkast: de bieren' },
  { id: 'n-kast1', name: 'Notelaren kastje', level: 1, w: 14, at: [93, 92], max: 2 },
  { id: 'n-kast2', name: 'Eiken kastje', level: 4, w: 14, at: [93, 92], max: 2 },
  { id: 'n-kast3', name: 'Berken kastje', level: 8, w: 14, at: [93, 92], max: 2 },
  { id: 'n-kast4', name: 'Rotan kastje', level: 12, w: 14, at: [93, 92], max: 2 },
  { id: 'n-kast5', name: 'Donker lederen kastje', level: 1, drop: true, w: 14, at: [93, 92], max: 2 },
  { id: 'r-rek1', name: 'Eiken boekenrek', level: 1, w: 20, at: [66, 76], max: 2 },
  { id: 'r-rek2', name: 'Crème boekenrek', level: 1, w: 18, at: [66, 76], max: 2 },
  { id: 'r-rek3', name: 'Vakkenrek', level: 1, w: 19, at: [66, 76], max: 2 },
  { id: 'r-rek4', name: 'Industrieel rek', level: 13, w: 19, at: [66, 76], max: 2 },
  { id: 'r-rek5', name: 'Bladerboog', level: 24, w: 22, at: [66, 76], max: 2 },
  { id: 'r-rek6', name: 'Art-decorek', level: 35, w: 20, at: [66, 76], max: 2 },
  { id: 'd-buffet1', name: 'Eiken pronkkast', level: 1, w: 18, at: [16, 80], max: 2 },
  { id: 'd-buffet2', name: 'Crème pronkkast', level: 1, w: 18, at: [16, 80], max: 2 },
  { id: 'd-buffet3', name: 'Notelaren pronkkast', level: 1, w: 18, at: [16, 80], max: 2 },
  { id: 'd-buffet4', name: 'Rode pronkkast', level: 1, w: 18, at: [16, 80], max: 2 },
  { id: 'd-buffet5', name: 'Notenhouten vitrinekast', level: 1, drop: true, w: 22, at: [16, 80], max: 2 },
  { id: 'd-laag5', name: 'Licht dressoir', level: 1, w: 42, at: [47, 79], max: 2 },
  { id: 'd-laag6', name: 'Notelaren dressoir', level: 16, w: 42, at: [47, 64], max: 2, wall: true },   // floats against the wall
  { id: 'd-laag7', name: 'Ribbeldressoir', level: 1, drop: true, w: 42, at: [47, 79], max: 2 },
  { id: 'd-laag8', name: 'Bladerdressoir', level: 1, drop: true, w: 42, at: [47, 79], max: 2 },
  { id: 'd-laag9', name: 'Landelijk dressoir', level: 1, drop: true, w: 42, at: [47, 79], max: 2 },
  { id: 'd-laag10', name: 'Notenhouten dressoir', level: 1, drop: true, w: 34, at: [47, 79], max: 2 },
  { id: 'k-spoel', name: 'Antieke spoelbak', level: 2, w: 26, at: [68, 77] },
  { id: 'k-hang', name: 'Antieke hangkast', level: 3, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 'k-zit', name: 'Antiek zithoekje', level: 5, w: 30, at: [75, 97] },
  { id: 'm-spoel', name: 'Moderne spoelbak', level: 8, w: 26, at: [68, 77] },
  { id: 'm-hang', name: 'Moderne hangkast', level: 10, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 'm-zit', name: 'Modern zithoekje', level: 14, w: 30, at: [75, 97] },
  { id: 's-spoel', name: 'Scandinavische spoelbak', level: 12, w: 26, at: [68, 77] },
  { id: 's-hang', name: 'Scandinavische hangkast', level: 18, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 's-zit', name: 'Scandinavisch zithoekje', level: 20, w: 30, at: [75, 97] },
  { id: 'i-spoel', name: 'Industriële spoelbak', level: 23, w: 26, at: [68, 77] },
  { id: 'i-hang', name: 'Industriële hangkast', level: 27, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 'i-zit', name: 'Industrieel zithoekje', level: 31, w: 30, at: [75, 97] },
  { id: 'b-spoel', name: 'Botanische spoelbak', level: 29, w: 26, at: [68, 77] },
  { id: 'b-hang', name: 'Botanische hangkast', level: 33, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 'b-zit', name: 'Botanisch zithoekje', level: 36, w: 30, at: [75, 97] },
  { id: 'l-spoel', name: 'Landelijke spoelbak', level: 1, drop: true, w: 26, at: [68, 77] },
  { id: 'l-hang', name: 'Landelijke hangkast', level: 1, drop: true, w: 22, at: [31, 42], max: 2, wall: true },
  { id: 'l-zit', name: 'Landelijk zithoekje', level: 1, drop: true, w: 30, at: [75, 97] },
  { id: 'w-robe1', name: 'Eiken kleerkast', level: 1, w: 20, at: [13, 76] },
  { id: 'w-robe2', name: 'Lage kledingkast', level: 1, w: 28, at: [13, 76] },
  { id: 'w-robe3', name: 'Open kledingkast', level: 1, w: 24, at: [13, 76] },
  { id: 'k-oven', name: 'Antieke ovenkast', level: 4, w: 13, at: [7, 77] },
  { id: 'm-oven', name: 'Moderne ovenkast', level: 16, w: 13, at: [7, 77] },
  { id: 's-oven', name: 'Scandinavische ovenkast', level: 22, w: 13, at: [7, 77] },
  { id: 'i-oven', name: 'Industriële ovenkast', level: 28, w: 13, at: [7, 77] },
  { id: 'b-oven', name: 'Botanische ovenkast', level: 38, w: 13, at: [7, 77] },
  { id: 'l-oven', name: 'Landelijke ovenkast', level: 1, drop: true, w: 13, at: [7, 77] },
  { id: 'w-robe4', name: 'Spiegelkast', level: 10, w: 20, at: [13, 76] },
  { id: 'w-robe5', name: 'Industriële locker', level: 17, w: 20, at: [13, 76] },
  { id: 'w-robe6', name: 'Eiken tweedeurskast', level: 25, w: 19, at: [13, 76] },
  { id: 'a-tafel1', name: 'Sierlijke eettafel', level: 1, w: 40, at: [58, 95] },
  { id: 'a-stoel1', name: 'Sierlijke stoel', level: 1, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-tafel2', name: 'Marmeren eettafel', level: 1, w: 40, at: [58, 95] },
  { id: 'a-stoel2', name: 'Crème kuipstoel', level: 1, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-tafel3', name: 'Botanische eettafel', level: 12, w: 40, at: [58, 95] },
  { id: 'a-stoel3', name: 'Bladerstoel', level: 12, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-tafel4', name: 'Stoere plankentafel', level: 18, w: 40, at: [58, 95] },
  { id: 'a-stoel4', name: 'Stoere stoel', level: 18, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-tafel5', name: 'Landelijke eettafel', level: 24, w: 40, at: [58, 95] },
  { id: 'a-stoel5', name: 'Landelijke kruisstoel', level: 24, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-tafel6', name: 'Ovale eettafel', level: 30, w: 40, at: [58, 95] },
  { id: 'a-tafel7', name: 'Notenhouten tafel', level: 1, drop: true, w: 40, at: [58, 95] },
  { id: 'a-stoel7', name: 'Notenhouten armstoel', level: 1, drop: true, w: 10.5, at: [46, 90], max: 4 },
  { id: 'a-stoel6', name: 'Ronde armstoel', level: 30, w: 10.5, at: [46, 90], max: 4 },
  { id: 'z-pilea1', name: 'Pannenkoekplantje', level: 1, w: 6.5, at: [14, 92], max: 4 },       // 🪴 Plant & co: in every room, anywhere (z-)
  { id: 'z-monstera1', name: 'Gatenplant', level: 1, w: 13, at: [10, 92], max: 4 },
  { id: 'z-calathea1', name: 'Pauwenplant', level: 1, w: 10.5, at: [90, 92], max: 4 },
  { id: 'z-lamp1', name: 'Staande lamp', level: 1, w: 7, at: [8, 92], max: 3 },
  { id: 'z-booglamp1', name: 'Booglamp', level: 1, w: 15, at: [90, 93], max: 3 },
  { id: 'z-tafellamp1', name: 'Tafellamp', level: 1, w: 4.8, at: [60, 74], max: 4, small: true },       // small: it fits on a table, a cabinet or a shelf
  { id: 'z-hanglamp1', name: 'Hanglamp', level: 1, w: 11, at: [50, 0], max: 3, ceil: true },   // hangs from the ceiling: it only slides sideways
  { id: 'z-bollenlamp1', name: 'Bollenlamp', level: 12, w: 15, at: [50, 0], max: 2, ceil: true },       // lampen 2: level 12, 16 and 18
  { id: 'z-biljartlamp1', name: 'Biljartlamp', level: 16, w: 20, at: [50, 0], max: 2, ceil: true },
  { id: 'z-kroonluchter1', name: 'Kroonluchter', level: 18, w: 14, at: [50, 0], max: 2, ceil: true },
  { id: 'z-kaars1', name: 'Kaarsenschaal', level: 1, w: 9, at: [50, 80], max: 3 },
  { id: 'z-bloem1', name: 'Droogbloemen', level: 1, w: 8, at: [60, 80], max: 3 },
  { id: 'z-orchidee1', name: 'Orchidee', level: 7, w: 8, at: [30, 85], max: 3 },       // decoratie 3: level 7 to 15
  { id: 'z-bloempot1', name: 'Gele bloempot', level: 8, w: 8, at: [40, 85], max: 3 },
  { id: 'z-wereldbol1', name: 'Wereldbol', level: 10, w: 7.5, at: [70, 85], max: 2 },
  { id: 'z-boekenstapel1', name: 'Boekenstapel', level: 11, w: 7.5, at: [50, 85], max: 3 },
  { id: 'z-boeket1', name: 'Boeket in vaas', level: 13, w: 8, at: [55, 85], max: 3 },
  { id: 'z-boekensteun1', name: 'Boekensteunen', level: 15, w: 8.5, at: [65, 85], max: 3 },
  { id: 'z-spiegel1', name: 'Passpiegel', level: 1, w: 11, at: [90, 93], max: 2, rooms: ['slaapkamer'] },       // spiegels: only in the bedroom
  { id: 'z-spiegel2', name: 'Ronde gouden spiegel', level: 1, w: 10, at: [74, 38], max: 3, wall: true, rooms: ['slaapkamer'] },
  { id: 'z-spiegel3', name: 'Boogspiegel met blaadjes', level: 1, w: 9.5, at: [30, 40], max: 3, wall: true, rooms: ['slaapkamer'] },
  { id: 'c-kast1', name: 'Collectiekast', level: 1, w: 20, at: [13, 77] },
  { id: 'u-bstoel3', name: 'Groene bureaustoel', level: 1, w: 18.5, at: [51, 84] },
  { id: 'u-bstoel2', name: 'Leren directiestoel', level: 15, w: 18.5, at: [51, 84] },
  { id: 'u-bstoel1', name: 'Gamestoel', level: 1, drop: true, w: 18.5, at: [51, 84] },
  { id: 'p-rek1', name: 'Trofeeënplank', level: 1, w: 27, at: [83, 38], wall: true },
  { id: 'g-bord1', name: 'Spijkerbord', level: 1, w: 31, at: [82, 61], wall: true },
  { id: 'q-plank1', name: 'Dubbele zweefplank', level: 1, w: 28, at: [79, 34], max: 4, wall: true },
  { id: 'q-plank2', name: 'Plank met steunen', level: 1, w: 27, at: [79, 34], max: 4, wall: true },
  { id: 'q-plank3', name: 'Vakkenwandrek', level: 13, w: 30, at: [79, 34], max: 4, wall: true },
  { id: 'q-plank4', name: 'Eenvoudige plank', level: 8, w: 27, at: [79, 34], max: 4, wall: true },
  { id: 'q-plank5', name: 'Plank met bladsteunen', level: 20, w: 27, at: [79, 34], max: 4, wall: true },
  { id: 'q-plank6', name: 'Dubbele lichte plank', level: 30, w: 27, at: [79, 34], max: 4, wall: true },
  { id: 't-tafel1', name: 'Lichte salontafel', level: 1, w: 28, at: [50, 97] },
  { id: 't-tafel2', name: '🎄 Kersttafel', level: 5, w: 28, at: [50, 97] },
  { id: 't-tafel3', name: 'Honingtafel met lade', level: 14, w: 28, at: [50, 97] },
  { id: 't-tafel4', name: 'Mahonie met goud', level: 20, w: 28, at: [50, 97] },
];
const STYLES = [['k', 'Antiek'], ['m', 'Modern'], ['s', 'Scandinavisch'], ['i', 'Industrieel'], ['b', 'Botanisch'], ['l', '🎁 Landelijk · uit quests']];
const SETS = { bureau: [['q', 'Wandplanken'], ['r', 'Boekenrekken', ['r-rek1', 'r-rek2', 'r-rek3']], ['u', 'Bureaustoelen'], ['c', 'Collectiekast'], ['p', 'Trofeeënplank'], ['g', 'Spijkerbord']], keuken: STYLES.map(([p, n]) => [p, n, ['fornuis', 'aanrecht', 'koelkast', 'spoel', 'hang', 'zit', 'oven', 'tafel', 'stoel']]),
  eetkamer: [['q', 'Wandplanken'], ['d', 'Pronkkasten', ['buffet']], ['d', 'Dressoirs', ['laag']], ['a', 'Eettafels A · tafel en stoelen'], ...STYLES.map(([p, n]) => [p, n + ' · tafel en stoelen', ['tafel', 'stoel']])],
  living: [['q', 'Wandplanken'], ['t', 'Salontafels'], ['r', 'Boekenrekken']], slaapkamer: [['q', 'Wandplanken'], ['w', 'Kleerkasten'], ['n', 'Nachtkastjes']] };
const KIND_PREFIX = { p: 'trofee', g: 'bord', c: 'collectie', n: 'nacht', w: 'robe', t: 'salon' };
const kindOf = id => (id[1] === '-' && KIND_PREFIX[id[0]]) || id.slice(2).replace(/\d+$/, '');     // fornuis, tafel, stoel ...

const TREE = { id: 'boom', name: 'Kerstboom', w: 34, at: [82, 94] };
const SOFA = { id: 'sofa', name: 'Zetel', w: 45, at: [49.5, 77] };
const SOFA_W = [36, 45, 44, 45, 50, 49, 48, 46, 47];
const RUG = { id: 'rug', name: 'Tapijt' };
const MYBED = { id: 'slaapbed', name: 'Bed', at: [71, 94] };        // which bed it is: home.bed ('bed' is the advent thing)
const furnOf = id => id === 'boom' ? TREE : id === 'sofa' ? SOFA : id === 'rug' ? RUG : id === 'slaapbed' ? MYBED : KITCHEN.find(k => k.id === id);
const RUGS = [[0, 'Geen tapijt', 1], [1, '🎄 Kersttapijt', 1], [2, 'Gebreid tapijt', 1], [3, 'Perzisch tapijt', 1],   // 1-3 standaard
  [4, 'Schapenvacht', 6], [5, 'Jutetapijt', 19], [6, 'Hop en gerst', 30],                                         // 4-6 hogere levels
  [7, 'Bloementapijt', 1, true], [8, 'Ruitjesmat', 1, true], [9, 'Maan en sterren', 1, true]];                    // 7-9 uit questbuit
const RUG_GROUPS = [['Standaard', [0, 1, 2, 3]], ['Met een hoger level', [4, 5, 6]], ['🎁 Uit questbuit (eender welke quest)', [7, 8, 9]]];
const RUG_AT = { eetkamer: [58, 56], living: [52, 58], bureau: [51, 54], slaapkamer: [35, 50], keuken: [50, 56] };   // midden en breedte in %
/* what stands lower on the screen stands in front; below the feet of the character it comes in front of them */
const furnZ = (room, y) => { const feet = CHAR_POS[room][1] + CHAR_POS[room][2];
  return y > feet ? Math.min(29, 21 + Math.ceil((y - feet) / 1.5)) : Math.max(6, Math.min(19, Math.round((y - 70) / 2) + 6)); };
/* plants, lamps and the like (z-) stand anywhere: on the floor, but also on a shelf or on top of a cabinet. Up on the wall they stand in front of the furniture behind them, but still behind the character */
const isDeco = id => id.startsWith('z-');
const decoZ = (room, y) => y < 72 ? 19 : furnZ(room, y);
/* you choose for yourself: 'v' = in front of everything that stands around it, 'a' = behind it (the bed, the cabinet, the sofa). Without a choice it follows its place */
const decoLayer = (room, it) => { const k = furnOf(it.id) || {};
  return it.o === 'v' ? 29 : it.o === 'a' ? 5 : k.wall ? 5 : k.small ? Math.min(28, decoZ(room, it.y) + 3) : decoZ(room, it.y); };   // small things (a table lamp) stand a little in front of what they stand on
const ROBE_RATIO = [1.635, 0.694, 1.204, 1.465, 1.473, 1.576];          // height / width of the three wardrobes
const BEDS = [[1, 'Houten bed', 1, 30], [2, 'Donzen bed', 11, 40], [3, 'Hemelbed', 36, 41], [4, '🎄 Kerstbed', 1, 42],
  [5, 'Gotisch bed', 8, 37, true], [6, 'Hotelbed', 14, 42], [7, 'Maanbed', 20, 39], [8, 'Rood gebreid bed', 8, 41]];   // nr, naam, level, breedte in %; true = een vondst uit quests (het gotische bed): het nieuwe bed 8 nam zijn plaats in de levels in
const WIN_X = { eetkamer: 50, living: 48.5, bureau: 32.5, slaapkamer: 49.5, keuken: 45 };   // middle of the window, % of the room
/* the window can be moved: r.wx = its middle (% of the room), r.wy = its bottom edge (cqw). The floor-to-ceiling ones always stand on the floor, so those only slide sideways */
const FLOOR_Y = 54;                                                                           // where the floor starts (cqw): 72% of a 4:3 room
const winDims = t => t.floor ? t.floor : [t.d[2] * 1.25, t.d[3] * 1.25];                      // width and height in cqw
/* from level 20 a room can have a second window: r.win2 with r.wx2 / r.wy2 */
const WIN2_LEVEL = 20;
const WK = { 1: ['win', 'wx', 'wy'], 2: ['win2', 'wx2', 'wy2'] };
function winSpot(r, room, k = 1){
  const [wn, wx, wy] = WK[k], t = WIN_TYPES.find(x => x.id === winClean(r[wn]).t), [wd, ht] = winDims(t);
  return { wd, ht, x: clamp(r[wx] === undefined ? (k === 2 ? (WIN_X[room] > 50 ? 20 : 78) : WIN_X[room]) : r[wx], wd / 2 + 1, 99 - wd / 2),
    bottom: t.floor ? FLOOR_Y : clamp(r[wy] === undefined ? 35 : r[wy], ht + 2, FLOOR_Y - 3), floor: !!t.floor };
}
const CHAR_POS = { eetkamer: [85, 36, 54], living: [50, 36, 56], bureau: [51, 33, 52], slaapkamer: [37, 38, 55], keuken: [61, 33, 55] }; // x, top, height (%)
const HAARDEN = [[1, 'Bakstenen haard', 1], [2, 'Natuurstenen haard', 18], [3, 'Witte sierhaard', 40]];   // nr, naam, level
const fireArt = () => `<path class="flame" d="M100 180C60 178 66 140 84 122C86 140 96 140 96 130C96 112 108 104 112 92C118 112 146 130 138 156C134 174 120 180 100 180Z" fill="#ff7a1a"/>
  <path class="flame b" d="M101 180C80 178 80 156 92 144C95 154 101 152 101 144C101 134 110 130 112 120C118 136 132 148 124 166C120 176 112 180 101 180Z" fill="#ffc42e"/>
  <path class="flame c" d="M102 180C92 178 92 166 99 158C101 164 106 162 106 156C112 164 118 172 110 178Z" fill="#fff3b0"/>
  <path d="M58 186l84-8M58 178l84 8" stroke="#5a3018" stroke-width="9" stroke-linecap="round"/>`;
const LG_PLACES = {                                   // plek: naam, vak [links, boven, breed, hoog] in % van de kamer, vorm
  slinger: ['Slingers op de muur', [0, 0, 100, 11], 'slinger'],
  gordijn: ['Lichtgordijn', [0, 0, 100, 46], 'gordijn'],
  venster: ['Rond het raam', null, 'venster'],
  haard: ['Rond de haard', [1.5, 46, 30, 31], 'kast'],
  boeken: ['Rond de collectiekast', [2, 24, 17, 38], 'boeken'],
  naambord: ['Rond je naambord', [45, 13, 22, 10], 'banner'],
  kleerkast: ['Rond de kleerkast', [2, 24, 22, 45], 'kast'],
  plank: ['Onder de wandplank', null, 'plank'],
};
const LG_ROOMS = { eetkamer: ['slinger', 'gordijn', 'venster'], living: ['slinger', 'gordijn', 'venster', 'haard'], bureau: ['slinger', 'gordijn', 'venster', 'boeken', 'naambord'],
  slaapkamer: ['slinger', 'gordijn', 'venster', 'kleerkast', 'plank'], keuken: ['slinger', 'gordijn', 'venster'] };
const LG_SHELF = { slaapkamer: [66, 28.5, 26, 5], keuken: [66, 25.5, 18, 5] };
const LG_AMOUNT = [['weinig', 'Weinig', .55], ['gezellig', 'Gezellig', 1], ['veel', 'Veel', 1.6], ['teveel', 'Veel te veel', 2.4]];
const LG_STYLES = [['twinkel', 'Twinkelen'], ['loop', 'Looplicht'], ['knipper', 'Samen knipperen'], ['wissel', 'Om en om'], ['golf', 'Zachte golf'], ['vast', 'Altijd aan']];
const lgStart = () => ({ plekken: ['slinger'], kleuren: ['rood', 'goud', 'groen', 'ijsblauw'], aantal: 'gezellig', stijl: 'twinkel' });
/* the same string, with more or fewer bulbs along it */
function lgSpread(pts, factor){
  const len = pts.slice(1).map((p, i) => Math.hypot(p[0] - pts[i][0], p[1] - pts[i][1])), total = len.reduce((a, b) => a + b, 0);
  const n = Math.max(2, Math.round((pts.length - 1) * factor));
  return Array.from({ length: n + 1 }, (_, k) => {
    let d = total * k / n, i = 0;
    while (i < len.length - 1 && d > len[i]) d -= len[i++];
    const t = len[i] ? Math.min(1, d / len[i]) : 0;
    return [pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t];
  });
}
function lgHtml(cfg, room, win, winBox, boxes){
  if (!cfg.plekken.length || !cfg.kleuren.length) return '';
  const factor = LG_AMOUNT.find(a => a[0] === cfg.aantal)[2], colors = cfg.kleuren.map(k => XL_COLORS[k][1]);
  let n = 0;
  return cfg.plekken.filter(p => LG_ROOMS[room].includes(p)).map(place => {
    const [, fixed, shape] = LG_PLACES[place], box = (boxes && boxes[place]) || (place === 'venster' ? winBox : place === 'plank' ? LG_SHELF[room] : fixed);
    const strings = shape === 'plank' ? [Array.from({ length: 25 }, (_, i) => [i / 24 * 100, 10 + Math.abs(Math.sin(i / 24 * Math.PI * 3)) * 90])] : xlStrings(shape, win);
    const wires = strings.map(pts => `<path d="M${pts.map(p => p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join('L')}"/>`).join('');
    const bulbs = strings.map(pts => lgSpread(pts, factor * (shape === 'slinger' ? .5 : 1)).map(([x, y]) => {
      n += 1;
      const delay = { twinkel: -((n * .47) % 2.6), loop: -(n % 8) * .18, knipper: 0, wissel: -(n % 2) * .6, golf: -(x / 100 * 2 + y / 200), vast: 0 }[cfg.stijl];
      return `<i style="left:${x.toFixed(1)}%;top:${y.toFixed(1)}%;--c:${colors[n % colors.length]};animation-delay:${delay.toFixed(2)}s"></i>`;
    }).join('')).join('');
    return `<div class="lg ${cfg.stijl} ${cfg.aantal}" style="left:${box[0]}%;top:${box[1]}%;width:${box[2]}%;height:${box[3]}%;z-index:${shape === 'kast' || shape === 'boeken' || shape === 'banner' ? 7 : 4}"><svg viewBox="0 0 100 100" preserveAspectRatio="none">${wires}</svg>${bulbs}</div>`;
  }).join('');
}
const HAARD_FIRE = [[26.8, 35.8, 46.5, 50.1], [25.8, 36.5, 47.8, 49.5], [25.5, 34.2, 48.7, 53.2]];
const SOFAS = [[1, 'Fauteuil', 1], [2, 'Tweezitter', 5], [3, 'Corduroy', 10], [4, 'Wolkenzetel', 16], [5, 'Hoekbank', 20], [6, 'Wolkenbank', 26], [7, 'Saliegroene hoekbank', 30], [8, 'Kussenbank', 33], [9, 'Koraalbank', 38]];
const SANTA_THINGS = ['vaas1', 'vaas2', 'vaas3', 'bier1', 'bier2', 'bier3', 'sdecor1', 'sdecor2', 'sdecor3', 'slamp1', 'slamp2', 'slamp3', 'ssnow1', 'ssnow2', 'ssnow3'];             // 🎅 only out of a Secret Santa package (0133)
const FINDS = ['koffie1', 'koffie2', 'koffie3', 'vlag1', ...SANTA_THINGS];                                       // things that only come out of quests
const FIND_NAMES = { koffie1: 'Espressomachine', koffie2: 'Filterkoffiezet', koffie3: 'Volautomaat', vlag1: 'Rebellievlag', vaas1: 'Zomerboeket', vaas2: 'Herfstboeket', vaas3: 'Lenteboeket', bier1: 'Cornet Oaked Blond', bier2: 'Chimay Blauw', bier3: 'St. Bernardus Abt 12', sdecor1: 'Eucalyptuskaarsen', sdecor2: 'Bronzen sculptuur', sdecor3: 'Judaspenningen in vaas', slamp1: 'Gouden booglamp', slamp2: 'Houten tafellamp', slamp3: 'Varenlamp', ssnow1: 'Sneeuwbol: Proost!', ssnow2: 'Sneeuwbol: Gezellig thuis', ssnow3: 'Sneeuwbol: Armpje drukken' };
const FIND_SIZE = { koffie1: 1.15, koffie2: 1.1, koffie3: 1.3, vlag1: 1.7, vaas1: 1, vaas2: 1, vaas3: .9, bier1: 1, bier2: 1.1, bier3: 1.05, sdecor1: 1.1, sdecor2: .9, sdecor3: .9, slamp1: .95, slamp2: .95, slamp3: .95, ssnow1: 1, ssnow2: 1, ssnow3: 1 };
/* photos never come out of quests (0108): the calendar hands them out. Somebody who found one early sees it alone until the others have it too. */
const hasPhoto = (uid, id) => adOwned(uid).includes(id) || (uid === me() && found(uid).has(id));
const myPhotos = uid => AD_PHOTOS.filter(id => hasPhoto(uid, id));
/* the paint tins stand by colour: light and brown, yellow and orange, red and pink, purple, blue, green */
const PAINT_ORDER = ['wit', 'creme', 'ivoor', 'linnen', 'zand', 'taupe', 'kiezel', 'steen', 'grijs', 'leisteen', 'antraciet', 'houtskool', 'mokka', 'karamel',
  'noot', 'chocolade', 'kaneel', 'boter', 'citroen', 'mosterd', 'oker', 'abrikoos', 'perzik', 'mandarijn', 'roest', 'terra', 'tomaat', 'koraal',
  'zalm', 'kers', 'wijn', 'flamingo', 'oudroze', 'poeder', 'framboos', 'fuchsia', 'lila', 'lavendel', 'mauve', 'druif', 'iris', 'pruim',
  'aubergine', 'babyblauw', 'ijsblauw', 'hemel', 'staalblauw', 'denim', 'kobalt', 'marine', 'nacht', 'petrol', 'turkoois', 'mint', 'pistache', 'salie',
  'eucalyptus', 'jade', 'limoen', 'olijf', 'mos', 'smaragd', 'dennengroen', 'bos'];
const wallsOf = type => ROOM_WALLS.filter(x => x.type === type).sort((a, b) => type === 'verf' ? PAINT_ORDER.indexOf(a.id) - PAINT_ORDER.indexOf(b.id) : 0);
const SPOTS = { frame: [[70, 28], [31, 22], [88, 28], [12, 18], [58, 52]], koffie: [[34, 50], [45, 50], [77, 51]], vlag: [[90, 66], [9, 66], [50, 62]] };
const isThing = id => FINDS.includes(id) || (AD_SIZE[id] !== undefined && id !== 'bed');
const thingName = id => FIND_NAMES[id] || (AD_ITEMS[id] || ['', 'Voorwerp'])[1];
const thingArt = (id, uid) => FINDS.includes(id) ? `<img src="${ART(id)}" alt="" draggable="false">` : adItemArt(id, uid);
const thingSize = id => FIND_SIZE[id] || AD_SIZE[id] || 1;
const sofaSrc = n => n <= 6 ? FURNITURE_IMAGES['sofa' + n] : ART('sofa' + n);

/* ---------- state ---------- */
const H = { host: null, view: 'house', edit: null, sel: null, winNo: 1, group: 'kamer', tab: 'muur', mine: true, wallTab: 'verf', locked: 0, walk: false,
  told: null, draft: null, draftUser: null, dirty: false, timer: null, saving: null, where: null, drag: false, roam: {}, petOn: {} };
const F = { rows: {}, at: 0, busy: false, broken: false };
const me = () => STATE.activeUser;
const hostId = () => ROOM_STATE.viewedUserId && findUser(ROOM_STATE.viewedUserId) ? ROOM_STATE.viewedUserId : me();
const own = () => H.host === me();
const profileOf = uid => APP_DATA.roomProfiles.find(r => r.userId === uid);
const loadoutOf = uid => (profileOf(uid) || {}).loadout || {};
const levelOf = uid => getPlayerLevelInfo(computePlayerXp(uid).total).level;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const num = (v, a, b, d) => Number.isFinite(+v) && v !== null && v !== '' ? clamp(+v, a, b) : d;
const attrSafe = css => css.replace(/"/g, '&quot;');
const copy = x => JSON.parse(JSON.stringify(x));

/* ---------- 🎁 what was found in quests (0107) ---------- */
async function loadFinds(force){
  if (F.busy || !me() || (!force && Date.now() - F.at < 60000)) return;
  F.busy = true;
  try {
    const { data, error } = await sb.from('user_house_items').select('user_id,item_id');
    F.at = Date.now();
    if (error){ if (!F.broken) console.warn('house finds not available (migration 0107 run?):', error.message); F.broken = true; return; }
    const rows = {};
    (data || []).forEach(r => (rows[r.user_id] = rows[r.user_id] || []).push(r.item_id));
    const changed = JSON.stringify(rows) !== JSON.stringify(F.rows);
    F.rows = rows; F.broken = false;
    if (changed) refresh();
  } finally { F.busy = false; }
}
const found = uid => new Set(F.rows[uid] || []);
function findName(ref){
  if (FIND_NAMES[ref]) return FIND_NAMES[ref];
  const k = KITCHEN.find(x => x.id === ref); if (k) return k.name;
  if (/^bed\d+$/.test(ref) && BEDS[+ref.slice(3) - 1]) return BEDS[+ref.slice(3) - 1][1];
  if (ref.startsWith('rug')) return RUGS[+ref.slice(3)][1];
  const f = FLOORS.find(x => 'floor-' + x.id === ref); return f ? f.name.replace('✨ ', '') : ref;
}
/* after a claimed quest: tell what turned up for the house */
async function announceFinds(){
  if (!me()) return;
  const { data, error } = await sb.rpc('house_new_finds');
  if (error){ console.warn('house_new_finds not available (migration 0107 run?):', error.message); return; }
  if (!data || !data.length) return;
  const busy = document.getElementById('qb-toast') && document.getElementById('qb-toast').classList.contains('show');
  setTimeout(() => showQuestToast(`<b>🎁 NIEUW VOOR JE HUISJE</b><span>${escapeHtml(data.map(findName).join(' + '))}</span><small>Mijn Huisje › Inrichten</small>`), busy ? 5200 : 600);
  F.at = 0; await loadFinds(true);
}

/* ---------- the house of somebody ---------- */
const unlocked = (list, id, lvl) => { const x = list.find(v => v.id === id); return !!x && !x.drop && lvl >= (x.minLevel || 1); };
const firstOpen = (list, ids, lvl) => ids.find(id => unlocked(list, id, lvl)) || list.find(x => !x.drop && lvl >= (x.minLevel || 1)).id;
function startRoom(room, lvl){
  const look = { living: [['terra', 'creme'], ['eik'], { t: 'standaard', g: 'zij', c: 'rood', s: 'open' }, 1],
    bureau: [['nacht', 'hemel', 'creme'], ['donker', 'eik'], { t: 'standaard', g: 'recht', c: 'creme', s: 'open' }, 3],
    slaapkamer: [['lavendel', 'poeder', 'creme'], ['tapijt-rood', 'eik'], { t: 'standaard', g: 'zij', c: 'paars', s: 'open' }, 2],
    eetkamer: [['salie', 'creme'], ['donker', 'eik'], { t: 'standaard', g: 'zij', c: 'groen', s: 'open' }, 3],
    keuken: [['creme'], ['tegel', 'eik'], { t: 'standaard', g: 'recht', c: 'ruit', s: 'open' }, 0] }[room];
  const [walls, floors, w, rug] = look;
  return { wall: firstOpen(ROOM_WALLS, walls, lvl), floor: firstOpen(FLOORS, floors, lvl), rug,
    win: winClean({ t: firstOpen(WIN_TYPES, [w.t], lvl), g: firstOpen(WIN_CURTAINS, [w.g], lvl), c: firstOpen(WIN_COLORS, [w.c], lvl), s: w.s }),
    lights: { plekken: [], kleuren: ['rood', 'goud', 'groen', 'ijsblauw'], aantal: 'gezellig', stijl: 'twinkel' }, items: [] };
}
const place = (id, x, y, s = 1, f = 1) => ({ id, x: +x.toFixed(2), y: +y.toFixed(2), s, f });
/* the first house is built from the old Hoekje: wall, window, sofa and everything that stood in it move along */
function freshHome(uid){
  const l = loadoutOf(uid), lvl = levelOf(uid);
  const sofa = getLevelSofa(uid);
  const home = { v: 1, where: (uid === me() && H.where) || 'living', sofa: sofa ? +sofa.id.slice(4) : 1, bed: 1, haard: 1, desk: null, deco: null, rooms: {} };
  for (const r in ROOMS) home.rooms[r] = startRoom(r, lvl);
  if (l.wall && ROOM_WALLS.some(w => w.id === l.wall)) home.rooms.living.wall = l.wall;
  if (l.win) home.rooms.living.win = winClean(l.win);
  const put = (room, id, x, y, f = 1) => { const k = furnOf(id), at = k && k.at; if (k && !k.drop && k.level > lvl) return; home.rooms[room].items.push(place(id, x !== undefined ? x : at[0], y !== undefined ? y : at[1], 1, f)); };
  put('living', 'boom'); put('living', 'sofa'); put('living', 't-tafel1'); home.rooms.living.items.push(place('z-pilea1', 33, 96));
  put('eetkamer', 'd-buffet1');
  const set = lvl >= 2 ? ['k-tafel', 'k-stoel'] : ['a-tafel1', 'a-stoel1'];
  put('eetkamer', set[0]); put('eetkamer', set[1], 46, 90); put('eetkamer', set[1], 70, 90, -1);
  ['k-hang', 'k-oven', 'k-fornuis', 'k-aanrecht', 'k-spoel', 'k-koelkast', 'k-zit'].forEach(id => put('keuken', id));
  put('slaapkamer', 'slaapbed'); put('slaapkamer', 'w-robe1'); put('slaapkamer', 'n-kast1'); put('slaapkamer', 'q-plank1', 79, 34);
  put('bureau', 'c-kast1'); home.rooms.bureau.items.push(place('desk', 50.5, 99)); put('bureau', 'u-bstoel3'); put('bureau', 'p-rek1'); put('bureau', 'g-bord1');
  for (const r in ROOMS) home.rooms[r].items.push(place('rug', RUG_AT[r][0], 98.5));
  for (const [ref, p] of Object.entries(l.stuff || {})){                       // the advent things, where they stood
    if (!AD_SIZE[ref] || !p) continue;
    if (ref === 'bed'){ home.bed = 4; continue; }
    const boxes = adBoxes(uid, 'desktop'), b = boxes[p.a] || boxes.floor;
    let x = clamp(b[0] + (+p.x || 0) * b[2], 4, 96), y = clamp((b[1] + (+p.y || 0) * b[3]) / 68.75 * 100, 8, 95);
    if (y < 55 && Math.abs(x - WIN_X.living) < 15){                          // the window hangs elsewhere now: not in front of it
      const free = [[30, 24], [68, 26], [14, 24], [90, 20]].find(([sx]) => !home.rooms.living.items.some(i => i.y < 55 && Math.abs(i.x - sx) < 12));
      if (free) [x, y] = free;
    }
    home.rooms.living.items.push(place(ref, x, y, clamp(+p.s || 1, .5, 2.5), p.f === -1 ? -1 : 1));
  }
  const old = xlSaved(uid);                                                  // the old Christmas lights, now per room
  if (old.plekken.length){
    const map = { living: { slinger: 'slinger', gordijn: 'gordijn', venster: 'venster' }, bureau: { boeken: 'boeken', banner: 'naambord' }, slaapkamer: { kast: 'kleerkast' } };
    for (const [r, m] of Object.entries(map)) Object.assign(home.rooms[r].lights, { plekken: old.plekken.map(p => m[p]).filter(Boolean), kleuren: old.kleuren.length ? [...old.kleuren] : ['warm'], stijl: old.stijl });
  }
  return home;
}
const knownItem = id => !!furnOf(id) || id === 'desk' || id === 'deco' || isThing(id);
const oneOf = (v, list, d) => list.includes(v) ? v : d;
/* only known things come through, so a saved house can never break the page */
function cleanHome(raw, uid){
  const lvl = levelOf(uid), x = raw && typeof raw === 'object' ? raw : {};
  const home = { v: 1, where: oneOf(x.where, Object.keys(ROOMS), 'living'), sofa: Math.round(num(x.sofa, 1, 9, 1)), bed: Math.round(num(x.bed, 0, BEDS.length, 1)), haard: Math.round(num(x.haard, 0, 3, 1)),
    desk: typeof x.desk === 'string' ? x.desk : null, deco: typeof x.deco === 'string' ? x.deco : null, rooms: {} };
  for (const r in ROOMS){
    const d = startRoom(r, lvl), s = (x.rooms && x.rooms[r]) || {}, L = s.lights || {};
    const only = (list, allowed) => Array.isArray(list) ? list.filter(v => allowed.includes(v)) : null;
    home.rooms[r] = {
      wall: oneOf(s.wall, ROOM_WALLS.map(w => w.id), d.wall), floor: oneOf(s.floor, FLOORS.map(f => f.id), d.floor), win: winClean(s.win || d.win), ...(s.win2 ? { win2: winClean(s.win2) } : {}),
      rug: RUGS[s.rug] ? +s.rug : d.rug,
      ...(s.wx !== undefined && s.wx !== null ? { wx: num(s.wx, 5, 95, WIN_X[r]) } : {}), ...(s.wy !== undefined && s.wy !== null ? { wy: num(s.wy, 10, 52, 35) } : {}),
      ...(s.win2 && s.wx2 !== undefined && s.wx2 !== null ? { wx2: num(s.wx2, 5, 95, 50) } : {}), ...(s.win2 && s.wy2 !== undefined && s.wy2 !== null ? { wy2: num(s.wy2, 10, 52, 35) } : {}),
      lights: { plekken: only(L.plekken, LG_ROOMS[r]) || [], kleuren: only(L.kleuren, Object.keys(XL_COLORS)) || d.lights.kleuren, aantal: oneOf(L.aantal, LG_AMOUNT.map(a => a[0]), 'gezellig'), stijl: oneOf(L.stijl, LG_STYLES.map(a => a[0]), 'twinkel') },
      items: (Array.isArray(s.items) ? s.items : []).filter(i => i && typeof i.id === 'string' && knownItem(i.id) && !((furnOf(i.id) || {}).rooms && !furnOf(i.id).rooms.includes(r))).slice(0, 40)
        .map(i => ({ id: i.id === 'deco' ? 'z-pilea1' : i.id, x: num(i.x, 0, 100, 50), y: (furnOf(i.id) || {}).ceil ? 0 : num(i.y, 0, 100, 80), s: num(i.s, .4, 3, 1), f: i.f === -1 ? -1 : 1, ...(isDeco(i.id) && (i.o === 'v' || i.o === 'a') ? { o: i.o } : {}) })),
    };
  }
  const sleep = home.rooms.slaapkamer.items;                      // a house saved before the bed could move: it stands where it always stood
  if (home.bed && !sleep.some(i => i.id === 'slaapbed')) sleep.unshift(place('slaapbed', MYBED.at[0], MYBED.at[1]));
  return home;
}
function homeOf(uid){
  if (H.draft && H.draftUser === uid && uid === me()) return H.draft;
  const saved = loadoutOf(uid).house;
  return saved ? cleanHome(saved, uid) : freshHome(uid);
}
function draft(){
  if (!H.draft || H.draftUser !== me()){ H.draft = copy(homeOf(me())); H.draftUser = me(); H.dirty = false; }
  return H.draft;
}
/* ---------- saving ---------- */
function schedule(ms = 900){ H.dirty = true; clearTimeout(H.timer); H.timer = setTimeout(flush, ms); }
function flush(){
  clearTimeout(H.timer); H.timer = null;
  if (H.saving) return H.saving.then(() => H.dirty ? flush() : null);
  if (!H.dirty || !H.draft || H.draftUser !== me()) return Promise.resolve();
  const uid = H.draftUser, value = copy(H.draft);
  H.dirty = false;
  let failed = false;
  H.saving = (async () => {
    const existing = profileOf(uid);
    const stored = await readBackRoomProfile();       // start from what the database holds, so nothing else gets lost
    const loadout = { ...((stored && stored.loadout) || (existing && existing.loadout) || {}), house: value };
    const bodyType = (stored && stored.bodyType) || (existing && existing.bodyType) || 'male';
    const res = await sb.from('room_profiles').upsert({ user_id: uid, body_type: bodyType, loadout }, { onConflict: 'user_id' });
    if (res.error) throw res.error;
    const row = profileOf(uid);
    if (row) row.loadout = loadout; else APP_DATA.roomProfiles.push({ userId: uid, bodyType, loadout });
  })().catch(e => {
    failed = true; H.dirty = true;
    console.error('saving the house failed:', e);
    showQuestToast('<b>Bewaren lukte niet</b><span>Verander nog iets om het opnieuw te proberen.</span>');
  }).then(() => { H.saving = null; if (!failed && !H.dirty && !H.edit && H.draftUser === uid) H.draft = null; });
  return H.saving;
}
addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') flush(); });

/* ---------- may you have it? '' = yes, otherwise why not yet ---------- */
const levelLock = (uid, lvl) => levelOf(uid) >= (lvl || 1) ? '' : `🔒 level ${lvl}`;
const furnLock = (uid, k) => k.drop ? (found(uid).has(k.id) ? '' : '🎁 uit quests') : levelLock(uid, k.level);
const rugLock = (uid, n) => RUGS[n][3] ? (found(uid).has('rug' + n) ? '' : '🎁 uit quests') : levelLock(uid, RUGS[n][2]);
const floorLock = (uid, f) => f.drop ? (found(uid).has('floor-' + f.id) ? '' : '🎁 uit quests') : levelLock(uid, f.minLevel);
const adKnown = () => !!(XADV.data && XADV.user === me());
const hasAdvent = (uid, ref) => !adKnown() || adOwned(uid).includes(ref);
/* what stands in a house is only drawn when it is really theirs (while that is still loading we trust what was saved) */
function visible(uid, id){
  if (id === 'kader2' || id === 'kader4') return hasPhoto(uid, id);            // a surprise stays hidden until it is really theirs
  if (FINDS.includes(id)) return F.broken || !F.at || found(uid).has(id);
  if (isThing(id)) return hasAdvent(uid, id);
  const k = furnOf(id);
  if (k && k.drop) return F.broken || !F.at || found(uid).has(id);
  return true;
}

/* ---------- drawing a room ---------- */
const svg = (vb, body) => `<svg viewBox="${vb}" aria-hidden="true">${body}</svg>`;
/* the Kroniek lies on the desk: tap it and the Lore book opens (it is part of the room, not something you can move or lose) */
const loreFresh = () => { try { return loreNewItems().length > 0; } catch (e) { return false; } };
const loreBookSvg = () => svg('0 0 120 106', `<defs><linearGradient id="lbk" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8a2f3b"/><stop offset="1" stop-color="#4d1721"/></linearGradient></defs>
  <ellipse cx="62" cy="99" rx="54" ry="5.5" fill="rgba(0,0,0,.28)"/>
  <rect x="15" y="15" width="98" height="82" rx="5" fill="#f3e3bd" stroke="#2b2320" stroke-width="4.5"/><path d="M104 22v70M108 24v68M19 91h86" stroke="#c9b283" stroke-width="1.6" fill="none"/>
  <rect x="6" y="6" width="98" height="82" rx="6" fill="url(#lbk)" stroke="#2b2320" stroke-width="4.5"/>
  <rect x="6" y="6" width="13" height="82" rx="6" fill="#2d0b10" opacity=".5"/><path d="M19 22v58M12 26h14M12 44h14M12 62h14" stroke="#e5b44c" stroke-width="2.2" fill="none" opacity=".9"/>
  <rect x="27" y="14" width="70" height="66" rx="3" fill="none" stroke="#e5b44c" stroke-width="2.4"/><rect x="30.5" y="17.5" width="63" height="59" rx="2" fill="none" stroke="#e5b44c" stroke-width="1" opacity=".7"/>
  <circle cx="62" cy="37" r="13" fill="rgba(0,0,0,.28)" stroke="#e5b44c" stroke-width="2.4"/><path d="M52 36q5-4 10 0 5-4 10 0v9q-5-3-10 0-5-3-10 0z" fill="#f6d37c" stroke="#a8741c" stroke-width="1.4" stroke-linejoin="round"/><path d="M62 36v9" stroke="#a8741c" stroke-width="1.4"/>
  <text x="62" y="68" text-anchor="middle" font-family="Chewy, Fredoka, sans-serif" font-size="13" letter-spacing="1" fill="#f6d37c" stroke="#2d0b10" stroke-width=".6">LORE</text>
  <path d="M82 88v15l5.5-4.5L93 103V88z" fill="#c4413b" stroke="#2b2320" stroke-width="3" stroke-linejoin="round"/>`);
const chestSvg = () => svg('0 0 120 80', `<path d="M8 34q0-28 52-28t52 28z" fill="#a8672f" stroke="#2b2320" stroke-width="4.5"/><rect x="8" y="34" width="104" height="42" rx="4" fill="#8a5527" stroke="#2b2320" stroke-width="4.5"/><path d="M30 12v64M90 12v64" stroke="#d8b25a" stroke-width="8"/><rect x="50" y="30" width="20" height="20" rx="3" fill="#ffd24a" stroke="#2b2320" stroke-width="3"/>`);
const bedOk = (uid, n) => n === 5 ? (F.broken || !F.at || found(uid).has('bed5')) : n !== 4 || hasAdvent(uid, 'bed');
const findItem = (home, room, test) => home.rooms[room].items.find(i => test(i.id));
function robeBox(home){
  const it = findItem(home, 'slaapkamer', id => id.startsWith('w-'));
  if (!it) return null;
  const w = furnOf(it.id).w * it.s, ht = w * ROBE_RATIO[+it.id.slice(-1) - 1] / .75;
  return { kleerkast: [it.x - w / 2, it.y - ht, w, ht] };
}
function cabinetBox(home){
  const it = findItem(home, 'bureau', id => id.startsWith('c-'));
  if (!it) return null;
  const w = furnOf(it.id).w * it.s, ht = w * 1.74 / .75;
  return [it.x - w / 2, it.y - ht, w, ht];
}
function shelfBox(home){
  const it = findItem(home, 'slaapkamer', id => id.startsWith('q-'));
  if (!it) return null;
  const w = furnOf(it.id).w * it.s, ht = w * [0.237, 0.186, 0.622, 0.202, 0.305, 0.258][+it.id.slice(-1) - 1] / .75;
  return [it.x - w / 2, it.y - ht * .25, w, 5];
}
function winRect(r, room){
  const s = winSpot(r, room);
  return [s.x - s.wd / 2, (s.bottom - s.ht) / .75, s.wd, s.ht / .75];
}
function lightsHtml(uid, home, room){
  if (!xmasActive()) return '';
  const r = home.rooms[room], gone = [];                                     // no lights around something that is not there
  if (room === 'living' && !home.haard) gone.push('haard');
  if (room === 'slaapkamer' && !robeBox(home)) gone.push('kleerkast');
  if (room === 'bureau' && !cabinetBox(home)) gone.push('boeken');
  if (room === 'slaapkamer' && !shelfBox(home)) gone.push('plank');
  const cfg = gone.length ? { ...r.lights, plekken: r.lights.plekken.filter(p => !gone.includes(p)) } : r.lights;
  const boxes = {};
  if (room === 'bureau' && cabinetBox(home)) boxes.boeken = cabinetBox(home);
  if (room === 'bureau') boxes.naambord = [45, 13, 22, getWornTitle(uid) ? 15.4 : 12.4];      // the plate is taller with a title on it
  if (room === 'slaapkamer'){ Object.assign(boxes, robeBox(home) || {}); if (shelfBox(home)) boxes.plank = shelfBox(home); }
  return lgHtml(cfg, room, winClean(r.win).t, winRect(r, room), boxes);
}
const live = o => !o.edit && !o.mini && !o.quiet;                             // may you tap things?
const tap = (o, name, label) => live(o) ? `data-hs="${name}" role="button" tabindex="0" aria-label="${escapeHtml(label)}"` : '';
function fixtures(uid, home, room, o){
  const r = home.rooms[room], mine = uid === me();
  const windowHtml = k => { const w = winClean(r[WK[k][0]]), sp = winSpot(r, room, k);
    return `<div class="hs-window ${mine && live(o) ? 'hs-clk' : ''} ${o.edit ? 'hs-wmove' : ''} ${o.edit && k === H.winNo && r.win2 ? 'hs-wsel' : ''}" data-w="${k}" ${mine ? tap(o, 'window', 'Raam') : ''} style="left:${sp.x.toFixed(1)}%;top:${(sp.bottom - sp.ht).toFixed(1)}cqw;width:${sp.wd.toFixed(1)}cqw;height:${sp.ht.toFixed(1)}cqw">${winSvg(w, sp.wd / sp.ht)}</div>`; };
  let out = windowHtml(1) + (r.win2 ? windowHtml(2) : '');
  if (room === 'living' && home.haard){
    const [l, top, fw, fh] = HAARD_FIRE[home.haard - 1];
    out += `<div class="hs-glow"></div><div class="hs-haard"><img src="${ART('haard' + home.haard)}" alt="${HAARDEN[home.haard - 1][1]}" draggable="false"><svg viewBox="52 88 98 104" preserveAspectRatio="xMidYMax meet" style="left:${l + fw * .08}%;top:${top + fh * .08}%;width:${fw * .84}%;height:${fh * .92}%">${fireArt()}</svg></div>`;
  }
  if (room === 'bureau'){
    const u = findUser(uid) || {}, level = getPlayerLevelInfo(computePlayerXp(uid).total);
    const temp = getTemporaryTitles(uid).map(x => x.icon).join('');
    const worn = getWornTitle(uid);
    out += `<div class="hs-plate ${live(o) ? 'hs-clk' : ''}" ${tap(o, 'progress', 'Voortgang')}><b>${escapeHtml(u.displayName || '')} ${temp}</b>${worn ? `<em>「${escapeHtml(worn.text)}」</em>` : ''}<span>Level ${level.level} · ${escapeHtml(level.title)}</span><i><u style="width:${level.progressPct}%"></u></i></div>
      <div class="hs-chest ${live(o) ? 'hs-clk' : ''}" ${tap(o, 'inventory', 'Schatkist: inventaris')}>${chestSvg()}${live(o) ? '<em class="hs-label">Schatkist</em>' : ''}</div>
      <div class="hs-lorebook ${live(o) ? 'hs-clk' : ''}" ${tap(o, 'kroniek', 'De Kroniek: lees de Lore')}>${loreBookSvg()}${live(o) ? '<em class="hs-btn hs-above">📖 Kroniek</em>' : ''}${live(o) && mine && loreFresh() ? '<i class="hs-newdot"></i>' : ''}</div>`;
  }
  return out;
}
function treeBadge(uid){
  const saved = xtSaved(uid), stars = xtStars(uid), mine = uid === me();
  return xtWinner(uid) ? '🏆 Mooiste boom' : !saved && mine ? '🎄 Versier me!' : `${stars ? '⭐ ' + stars + ' · ' : ''}🎄 ${mine ? 'Versier je boom' : 'Kerstboom'}`;
}
const deskId = (uid, home) => home.desk && FURNITURE_IMAGES[home.desk] && (!DESK_LEVELS.some(d => d.id === home.desk && levelOf(uid) < d.minLevel)) ? home.desk : getRoomFurnitureId(uid, 'desk');
const decoOf = (uid, home) => DECO_LEVELS.find(d => d.id === home.deco && levelOf(uid) >= d.minLevel) || getLevelDeco(uid) || DECO_LEVELS[0];
/* ---- the growing things: the cabinet fills with finds, the shelf with trophies, the board with beer coasters ---- */
const findCount = uid => [...found(uid)].filter(id => !id.startsWith('kader')).length;
const cabinetStage = uid => { const n = findCount(uid); return n >= 16 ? 3 : n >= 8 ? 2 : 1; };
const TROPHIES = uid => {
  const battles = APP_DATA.nicknameBattles.filter(b => { if (b.status !== 'finished' || !b.winnerNicknameId) return false; const n = APP_DATA.nicknames.find(x => x.id === b.winnerNicknameId); return n && n.createdByUserId === uid; }).length;
  const reign = getLongestReignEver(uid), nick = APP_DATA.nicknames.filter(n => n.createdByUserId === uid).length, beer = getBeerUserStats(uid).ratingsCount,
    poem = APP_DATA.poems.filter(p => p.authorUserId === uid).length, brew = getBeerMilestoneProgress(uid).earnedCount, titles = getTemporaryTitles(uid).length;
  return [['👑', 'Abt Lord', reign, 'dagen aan de macht', [7, 30, 90].filter(x => reign >= x).length, 'bij 7, 30 en 90 dagen'],
    ['🏷️', 'Nicknames', nick, 'bedacht', Math.floor(nick / 5), 'per 5'], ['🍺', 'Beer Club', beer, 'bieren beoordeeld', Math.floor(beer / 10), 'per 10'],
    ['✍️', 'Poëzie', poem, 'gedichten', Math.floor(poem / 5), 'per 5'], ['⚔️', 'Battles', battles, 'gewonnen', battles, 'per overwinning'],
    ['🍻', 'Brewery', brew, 'mijlpalen', brew, 'per mijlpaal'], ['🎖️', 'Ereplaats', titles, 'huidige titels', titles, 'per titel die je nu draagt']];
};
const trophyCount = uid => TROPHIES(uid).reduce((n, t) => n + t[4], 0);
const shelfStage = uid => { const n = trophyCount(uid); return n >= 20 ? 3 : n >= 8 ? 2 : 1; };
const COASTER_SPOTS = [[17, 30], [39, 30], [61, 30], [83, 30], [28, 70], [50, 70], [72, 70]];
function coasterPins(uid){
  const p = getBeerMilestoneProgress(uid), n = p.earnedCount;
  return COASTER_SPOTS.slice(0, Math.min(7, p.total || 7, n + 1)).map(([x, y], i) => `<img class="hs-pin ${i < n ? '' : 'hs-next'}" style="left:${x}%;top:${y}%" src="${ART('viltje' + (i < n ? i + 1 : 8))}" alt="" draggable="false">`).join('');
}
const furnPic = (uid, id) => id.startsWith('c-') ? ART('c-kast' + cabinetStage(uid)) : id.startsWith('p-') ? ART('p-rek' + shelfStage(uid)) : ART(id);
function itemHtml(uid, home, room, it, i, o){
  const mine = uid === me(), sel = o.edit && H.sel === i ? ' hs-sel' : '';
  const box = (cls, style, inner, action = '', title = '') => `<div class="hs-item ${cls}${sel} ${action ? 'hs-clk' : ''}" data-i="${i}" ${action} title="${escapeHtml(title)}" style="left:${it.x}%;top:${it.y}%;${style}">${inner}</div>`;
  const flip = inner => `<span class="hs-flip" style="transform:scaleX(${it.f})">${inner}</span>`;
  const btn = (text, cls = '') => live(o) ? `<em class="hs-btn ${cls}">${text}</em>` : '';
  const img = (src, alt) => `<img src="${src}" alt="${escapeHtml(alt)}" draggable="false">`;
  if (!visible(uid, it.id)) return '';
  if (isThing(it.id)){
    const note = live(o) && mine && it.id.startsWith('gift_') && !!myLetter();
    return box(`hs-thing ${note ? 'hs-noted' : ''}`, `--s:${(8.5 * thingSize(it.id) * it.s).toFixed(2)}cqw`, flip(thingArt(it.id, uid)), note ? tap(o, 'letter', 'Lees het briefje') : '', note ? 'Tik om het briefje te lezen' : thingName(it.id));
  }
  const z = y => `z-index:${furnZ(room, y)};`, width = w => `width:${(w * it.s).toFixed(1)}%;`;
  if (it.id === 'boom'){
    if (!xmasActive()) return '';
    return box('hs-furn hs-boom', width(TREE.w) + z(it.y), `<span class="hs-flip">${xtSvg(xtSaved(uid))}</span>${btn(treeBadge(uid))}${typeof ssRoomGifts === 'function' ? ssRoomGifts(uid, o) : ''}`, tap(o, 'tree', 'Kerstboom'), 'Kerstboom');
  }
  if (it.id === 'rug'){ const n = home.rooms[room].rug; return n && visibleRug(uid, n) ? box('hs-furn hs-rug', width(RUG_AT[room][1]) + 'z-index:4;', flip(img(ART('rug' + n), RUGS[n][1])), '', RUGS[n][1]) : ''; }
  if (it.id === 'sofa') return box('hs-furn', width(SOFA_W[home.sofa - 1]) + z(it.y), flip(img(sofaSrc(home.sofa), 'Zetel')), '', 'Zetel');
  if (it.id === 'slaapbed'){                                       // a little behind what stands at the same height (the nightstand)
    if (!home.bed || !bedOk(uid, home.bed)) return '';
    const name = BEDS[home.bed - 1][1];
    return box('hs-furn', width(BEDS[home.bed - 1][3]) + z(it.y - 6), flip(img(ART('bed' + home.bed), name)), '', name);
  }
  if (it.id === 'desk'){
    return box('hs-furn hs-desk', width(47) + z(it.y), deskArtHtml(deskId(uid, home), '', '') + (mine ? btn('🪪 Titel', 'hs-desktag') : ''), mine ? tap(o, 'desk', 'Bureau: kies je titel') : '', 'Bureau');
  }
  if (it.id === 'deco'){ const d = decoOf(uid, home); return box('hs-furn hs-deco', width(13) + z(it.y), flip(d.svg), '', d.name); }
  const k = furnOf(it.id), style = width(k.w) + (isDeco(it.id) ? `z-index:${decoLayer(room, it)};` : k.wall || it.id.startsWith('g-') ? 'z-index:5;' : z(it.y)), pic = flip(img(furnPic(uid, it.id), k.name));
  if (it.id.startsWith('g-')) return box('hs-furn', style, pic + coasterPins(uid) + btn('🍻 Bierviltjes', 'hs-under'), tap(o, 'coasters', 'Bierviltjes'), k.name);
  if (it.id.startsWith('p-')) return box('hs-furn', style, pic + btn('🏅 Trofeeën', 'hs-above'), tap(o, 'trophies', 'Trofeeën'), k.name);
  if (it.id.startsWith('c-')) return box('hs-furn', style, pic + btn('🏆 Collectie', 'hs-above'), tap(o, 'collection', 'Collectie'), k.name);
  if (it.id.startsWith('w-') && mine) return box('hs-furn hs-robe', style, pic + btn('👗 Omkleden'), tap(o, 'wardrobe', 'Kleerkast'), k.name);
  if (k.msg && mine && live(o)) return box('hs-furn', style, pic + `<em class="hs-label">${k.label}</em>`, tap(o, 'fridge', k.label), k.name);
  if (/^r-rek[123]$/.test(it.id) && mine && mailHasPost()){      // your post lies in the shelf: only you see it, and only you can open it
    return box('hs-furn hs-bookpost', style, flip(img(ART(it.id + 'v'), k.name)) + (live(o) ? `<em class="hs-btn hs-above">💌 Je post</em>${mailUnread() ? '<i class="hs-newdot"></i>' : ''}` : ''), tap(o, 'mail', 'Lees je post'), 'Je post: tik om te lezen');
  }
  return box('hs-furn' + (k.ceil ? ' hs-ceil' : ''), style, pic, '', k.name);
}
const visibleRug = (uid, n) => !RUGS[n][3] || F.broken || !F.at || found(uid).has('rug' + n);
/* ---------- 🐾 the pet wanders: it strolls, naps, and now and then goes to another room (often after you) ---------- */
const petZ = (room, y) => Math.min(29, furnZ(room, y) + 6);
function roamOf(uid){ return H.roam[uid] || (H.roam[uid] = { room: homeOf(uid).where, x: 20, y: 94, dir: 1, mode: 'sit' }); }
function petHtml(uid, room, o){
  const pet = getUserPet(uid);
  if (!pet) return '';
  const p = roamOf(uid);
  if (p.room !== room) return '';
  const clickable = uid === me() && live(o);
  return `<div class="hs-pet hs-${p.mode} ${clickable ? 'hs-clk' : ''}" data-pet="${uid}" ${clickable ? tap(o, 'pet', pet.name) : ''} style="left:${p.x}%;top:${p.y}%;width:${(11 * (1 + (petScale(pet.species) - 1) * .6)).toFixed(1)}%;z-index:${petZ(room, p.y)}"><span style="transform:scaleX(${p.dir})"><img src="${pet.img}" alt="${escapeHtml(pet.name)}" draggable="false"></span><em>💤</em></div>`;
}
const petEls = uid => document.querySelectorAll(`.hs-pet[data-pet="${uid}"]`);
function petShow(uid, seconds){
  const p = H.roam[uid];
  petEls(uid).forEach(el => {
    el.style.setProperty('--t', seconds + 's'); el.style.left = p.x + '%'; el.style.top = p.y + '%'; el.style.zIndex = petZ(p.room, p.y);
    el.firstElementChild.style.transform = `scaleX(${p.dir})`;
    el.classList.remove('hs-sit', 'hs-walk', 'hs-sleep'); el.classList.add('hs-' + p.mode);
  });
}
function petWalk(uid, x, y, done){
  const p = H.roam[uid], t = +Math.max(.8, Math.hypot(x - p.x, (y - p.y) * .75) / 15).toFixed(2);
  p.dir = x < p.x ? -1 : 1; Object.assign(p, { x, y, mode: 'walk' }); petShow(uid, t);
  setTimeout(() => { p.mode = 'sit'; petShow(uid, 0); done(); }, t * 1000);
}
const petSpot = () => [Math.round(10 + Math.random() * 80), Math.round(89 + Math.random() * 10)];
function petLife(uid){
  if (!document.querySelector(`.hs-scene[data-owner="${uid}"]`) || !getUserPet(uid)){ H.petOn[uid] = false; return; }
  const p = roamOf(uid), again = (a, b) => setTimeout(() => petLife(uid), (a + Math.random() * (b - a)) * 1000), roll = Math.random();
  if (roll < .18){ p.mode = 'sleep'; petShow(uid, 0); again(6, 11); return; }
  if (roll < .42){                                            // off to another room: out through one side, in through the other
    const rooms = Object.keys(ROOMS).filter(r => r !== p.room), owner = homeOf(uid).where;
    const next = owner !== p.room && Math.random() < .6 ? owner : rooms[Math.floor(Math.random() * rooms.length)], exit = Math.random() < .5 ? 3 : 97;
    petWalk(uid, exit, p.y, () => {
      petEls(uid).forEach(el => el.remove());
      Object.assign(p, { room: next, x: 100 - exit });
      document.querySelectorAll(`.hs-scene[data-owner="${uid}"][data-room="${next}"]`).forEach(sc =>
        sc.insertAdjacentHTML('beforeend', petHtml(uid, next, { edit: sc.classList.contains('hs-editing'), mini: !!sc.closest('.hs-cell') })));
      setTimeout(() => petWalk(uid, ...petSpot(), () => again(2, 5)), 60);
    });
    return;
  }
  petWalk(uid, ...petSpot(), () => again(2, 6));
}
/* 📦 during the Christmas weeks your box with things waits in a corner of every room */
const placedIds = home => new Set(Object.values(home.rooms).flatMap(r => r.items.map(i => i.id)));
const boxThings = (uid, home) => { const used = placedIds(home); return [...new Set([...adOwned(uid), ...myPhotos(uid)])].filter(ref => isThing(ref) && !used.has(ref)); };
function boxHtml(uid, home, o){
  if (!xmasActive() || o.mini || o.edit || o.quiet) return '';
  const mine = uid === me(), n = boxThings(uid, home).length, name = (findUser(uid) || {}).displayName || '';
  return `<button type="button" class="hs-giftbox ${mine && n ? 'hs-full' : ''}" data-hs="${mine ? 'box' : 'notyours'}" aria-label="${mine ? `Mijn doos: ${n} spullen` : 'Doos van ' + escapeHtml(name)}" title="📦 ${mine ? 'Mijn doos' : 'Doos van ' + escapeHtml(name)}">
    <img src="${ART('doos-' + (/atti/i.test(name) ? 'atti' : 'gewoon'))}" alt="" draggable="false">${mine && n ? `<i>${n}</i>` : ''}</button>`;
}
function sceneHtml(uid, home, room, o = {}){
  const r = home.rooms[room], here = home.where === room, [x, y, ht] = CHAR_POS[room], u = findUser(uid) || {};
  const wall = ROOM_WALLS.find(w => w.id === r.wall), floor = FLOORS.find(f => f.id === r.floor);
  let character = '';
  if (here){
    const prof = getUserRoomProfile(uid);
    character = `<div class="hs-me ${o.walk ? 'hs-walkin' : ''}" style="left:${x}%;top:${y}%;height:${ht}%">${renderPersonalCharacterSvg({ ...prof.loadout, bodyType: prof.bodyType }, { size: 340 })}</div>
      ${o.mini ? '' : `<span class="hs-name" style="left:${x}%;top:${y + ht - 5}%">${escapeHtml(u.displayName || '')}</span>`}`;
  }
  return `<div class="hs-scene ${o.edit ? 'hs-editing' : ''}" data-owner="${uid}" data-room="${room}">
    <div class="hs-wall ${wall.id === 'classic' ? 'hs-classic' : ''}" style="${attrSafe(roomWallCss(wall, 'cqw'))}"></div><div class="hs-floor" style="background:${attrSafe(floor.css)}"></div>${lightsHtml(uid, home, room)}${fixtures(uid, home, room, o)}${character}
    ${r.items.map((it, i) => itemHtml(uid, home, room, it, i, o)).join('')}${petHtml(uid, room, o)}${boxHtml(uid, home, o)}</div>`;
}

/* ---------- the house from outside ---------- */
const SUN_HOURS = [[8.7, 17], [8, 17.9], [7, 18.8], [6.7, 20.5], [5.8, 21.3], [5.5, 21.9], [5.8, 21.8], [6.5, 21], [7.3, 19.9], [8, 18.8], [7.8, 17.1], [8.6, 16.7]];
function skyNow(){
  const p = Object.fromEntries(new Intl.DateTimeFormat('en-GB', { timeZone: 'Europe/Brussels', month: 'numeric', hour: 'numeric', minute: 'numeric', hourCycle: 'h23' }).formatToParts(new Date()).map(x => [x.type, x.value]));
  const [up, down] = SUN_HOURS[+p.month - 1], t = +p.hour + +p.minute / 60;
  return t >= up && t < down ? 'day' : 'night';
}
function yardHtml(inner){
  const night = skyNow() === 'night';
  const orb = night
    ? '<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="46" fill="#fff6c8" opacity=".14"/><path d="M62 14C36 16 20 36 24 58C28 80 52 92 74 80C52 78 40 62 42 46C43 32 50 20 62 14Z" fill="#ffefb0" stroke="#2b2320" stroke-width="4" stroke-linejoin="round"/><circle cx="36" cy="52" r="4" fill="#e8d488"/><circle cx="46" cy="70" r="3" fill="#e8d488"/></svg>'
    : '<svg viewBox="0 0 100 100"><g class="hs-sunrays" stroke="#ffb71f" stroke-width="6" stroke-linecap="round">' + Array.from({ length: 10 }, (_, i) => `<path d="M50 4V17" transform="rotate(${i * 36} 50 50)"/>`).join('') + '</g><circle cx="50" cy="50" r="25" fill="#ffd93d" stroke="#2b2320" stroke-width="4"/><circle cx="42" cy="46" r="3" fill="#2b2320"/><circle cx="58" cy="46" r="3" fill="#2b2320"/><path d="M40 57q10 9 20 0" fill="none" stroke="#2b2320" stroke-width="3.5" stroke-linecap="round"/></svg>';
  const stars = night ? [[20, 8], [31, 20], [63, 6], [74, 17], [86, 8], [93, 28], [10, 34], [16, 52], [92, 52], [56, 22], [43, 5], [5, 66], [96, 70], [80, 36], [25, 34]]
    .map(([x, y], i) => `<span class="hs-star" style="left:${x}%;top:${y * .55}%;font-size:${[9, 13, 7][i % 3]}px;animation-delay:-${(i * .37 % 2.8).toFixed(2)}s">${i % 4 ? '●' : '✦'}</span>`).join('') : '';
  const cloud = (x, y, d) => `<svg class="hs-cloud" style="left:${x}%;top:${y}px;animation-delay:-${d}s" viewBox="0 0 120 60"><path d="M22 52C4 52 4 28 24 28C22 10 52 2 62 20C72 6 100 12 96 30C118 28 118 52 98 52Z" fill="#fff" stroke="#9cc9e6" stroke-width="3" stroke-linejoin="round"/></svg>`;
  const tuft = (x, y) => `<path d="M${x} ${y}q-3-14-9-18M${x} ${y}q0-16 2-24M${x} ${y}q4-12 11-16" stroke="${night ? '#2f6b45' : '#3f9a45'}" stroke-width="4" fill="none" stroke-linecap="round"/>`;
  const flower = (x, y, c) => `<circle cx="${x}" cy="${y}" r="6" fill="${c}" stroke="#2b2320" stroke-width="2"/><circle cx="${x}" cy="${y}" r="2.2" fill="#ffd93d"/>`;
  const grass = `<svg class="hs-grass" viewBox="0 0 800 150" preserveAspectRatio="none"><path d="M0 62C120 20 250 70 400 48C560 22 690 66 800 34V150H0Z" fill="${night ? '#24563a' : '#7cc95a'}" stroke="#2b2320" stroke-width="3"/>
    <path d="M0 104C150 76 300 118 470 96C620 76 720 108 800 88V150H0Z" fill="${night ? '#1b432d' : '#5fb245'}"/>
    ${[[24, 96], [64, 132], [150, 138], [300, 140], [520, 138], [690, 126], [768, 98], [740, 142]].map(([x, y]) => tuft(x, y)).join('')}
    ${night ? '' : [[44, 118, '#ff7fa8'], [112, 128, '#fff'], [668, 140, '#fff'], [752, 120, '#ff7fa8']].map(a => flower(...a)).join('')}</svg>`;
  return `<div class="hs-yard ${night ? 'hs-night' : ''}"><div class="hs-sky">${stars}${night ? '' : cloud(58, 12, 4) + cloud(20, 64, 21)}</div><div class="hs-orb" title="${night ? 'Maan' : 'Zon'}">${orb}</div>${grass}${inner}</div>`;
}
function mailboxHtml(uid){
  const mine = uid === me(), fresh = mine && mailUnread(), post = mine && mailHasPost();
  return `<button type="button" class="hs-mailbox ${fresh ? 'hs-new' : ''}" data-hs="mail" aria-label="Brievenbus">${fresh ? '<em class="hs-mailsay">💌 Je hebt post!<br>Tik mij open</em>' : ''}${svg('0 0 80 112', `<rect x="34" y="70" width="12" height="40" fill="#7a4d27" stroke="#2b2320" stroke-width="3"/><path d="M8 74V38Q8 12 40 12T72 38V74Z" fill="#c9262c" stroke="#2b2320" stroke-width="4"/><path d="M12 30Q18 16 40 16T68 30Q56 24 40 24T12 30Z" fill="#fff"/><rect x="21" y="44" width="38" height="7" rx="3.5" fill="#2b2320"/>${post ? '<path d="M24 36h32v14H24z" fill="#fff6dc" stroke="#2b2320" stroke-width="2.5"/><path d="M24 36l16 9 16-9" fill="none" stroke="#2b2320" stroke-width="2.5"/>' : ''}<path d="M66 40V14h12v9H66" fill="#ffd24a" stroke="#2b2320" stroke-width="3"/>`)}<small>Brievenbus</small></button>`;
}
function houseHtml(uid, home){
  const mine = uid === me(), name = (findUser(uid) || {}).displayName || '';
  return yardHtml(`<div class="hs-garden"><div class="hs-house">
      <div class="hs-roof">${svg('0 0 400 80', '<rect x="300" y="6" width="26" height="46" fill="#a85a44" stroke="#2b2320" stroke-width="3"/><path d="M2 78L200 6L398 78Z" fill="#8f2230" stroke="#2b2320" stroke-width="3" stroke-linejoin="round"/>' + (xmasActive() ? '<path d="M2 78L200 6L398 78L368 76Q354 62 338 66Q322 48 300 52Q290 34 262 40Q240 18 220 24L200 14L180 24Q160 18 138 40Q112 34 100 52Q80 48 64 66Q46 62 32 76Z" fill="#fff"/>' : '')).replace('<svg ', '<svg preserveAspectRatio="none" ')}</div>
      <div class="hs-title">${mine ? 'Mijn Huisje' : 'Huisje van ' + escapeHtml(name)}</div>
      <div class="hs-grid">${Object.entries(ROOMS).map(([id, r]) => `<div class="hs-cell" data-hs="room" data-room-id="${id}" role="button" tabindex="0" aria-label="${r.name}">
        <span class="hs-tag">${r.icon} ${r.name}</span>${home.where === id ? `<span class="hs-here">📍 ${escapeHtml(name)} is hier</span>` : ''}${sceneHtml(uid, home, id, { mini: true })}</div>`).join('')}</div></div>
      ${mailboxHtml(uid)}</div>`) + `<p class="hs-hint">${mine ? 'Tik op een kamer om binnen te gaan.' : 'Je kunt rondkijken, maar niets verplaatsen.'}</p>`;
}
function roomHtml(uid, home, room){
  const mine = uid === me(), gift = mine && myLetter() && adOwned(uid).some(r => r.startsWith('gift_'));
  return `<div class="hs-frame">${sceneHtml(uid, home, room, { walk: H.walk })}</div>
    <div class="hs-nav"><button type="button" class="hs-pill" data-hs="room" data-room-id="house">🏠 Huisje</button>${Object.entries(ROOMS).map(([id, x]) => `<button type="button" class="hs-pill ${room === id ? 'hs-on' : ''}" data-hs="room" data-room-id="${id}">${x.icon} ${x.name}</button>`).join('')}</div>
    ${mine ? `<div class="hs-tools-row"><button type="button" class="hs-pill" data-hs="edit">🎨 Inrichten</button><button type="button" class="hs-pill" data-hs="pet">🐾 Huisdier</button>${xmasActive() ? '<button type="button" class="hs-pill hs-xmas" data-hs="lights">✨ Kerstlichtjes</button>' : ''}${gift ? '<button type="button" class="hs-pill" data-hs="letter">💌 Briefje bij mijn cadeau</button>' : ''}</div>` : ''}
    <p class="hs-hint">${mine ? 'Je mannetje loopt vanzelf mee. Meubels met een gele gloed kun je aantikken.' : 'Bezoekers zien alles zoals de eigenaar het zette.'}</p>`;
}
/* the whole page (index.html calls this instead of the old Hoekje) */
/* where are you in your level: the bar, and how many XP you still need */
function levelCardHtml(uid){
  let lv; try { lv = getPlayerLevelInfo(computePlayerXp(uid).total); } catch (e) { return ''; }
  const left = lv.nextTitle ? lv.xpToNext - lv.currentTierXp : 0;
  return `<div class="room-beer-card sticker-card clickable hs-levelcard" onclick="openRoomProgressModal('${uid}')" title="📈 Voortgang">
      <div class="room-beer-title">⭐ LEVEL ${lv.level} · ${escapeHtml(lv.title)}</div>
      <div class="room-xp-bar hs-xpbar" style="max-width:none"><div class="room-xp-bar-fill" style="width:${Math.max(4, lv.progressPct)}%"></div></div>
      <div class="hs-xpline">${lv.nextTitle ? `<b>${lv.currentTierXp} / ${lv.xpToNext} XP</b> · nog <b>${left} XP</b> tot level ${lv.level + 1} (${escapeHtml(lv.nextTitle)})` : 'Hoogste level bereikt 🎉'}</div></div>`;
}
function page(){
  const uid = hostId();
  if (H.host !== uid){ H.host = uid; H.view = 'house'; }
  setTimeout(() => loadFinds(), 0);
  if (H.told !== me()){ H.told = me(); setTimeout(announceFinds, 800); }      // finds from a quest claimed somewhere else
  adv();
  if (!XMAS.data && !XMAS.broken && !XMAS.busy && me()) setTimeout(loadXmas, 0);
  setTimeout(afterPaint, 0);
  const home = homeOf(uid), user = findUser(uid), beer = getBeerMilestoneProgress(uid);
  const inner = H.view === 'house' ? houseHtml(uid, home) : roomHtml(uid, home, H.view);
  H.walk = false;
  return `<div class="hs-page ${getTemporaryTitles(uid).map(t => 'room-title-' + t.key).join(' ')}">
    ${renderRoomUserSwitcher(uid)}
    <div class="hs">${inner}</div>
    ${levelCardHtml(uid)}
    <div class="room-beer-card sticker-card clickable" onclick="openBeerMilestonesModal('${uid}')" title="🍺 Brewery Milestones">
      <div class="room-beer-title">🍻 BREWERY MILESTONES · ${beer.earnedCount}/${beer.total}</div>${renderBeerProgressBar(uid)}</div>
    ${uid !== me() ? `<p class="room-viewonly-note">👀 You're visiting ${escapeHtml(user.displayName)}'s house — only they can rearrange it.</p>` : ''}
  </div>`;
}
function afterPaint(){
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  if (!H.petOn[H.host] && getUserPet(H.host)){ H.petOn[H.host] = true; setTimeout(() => petLife(H.host), 1500); }
  if (H.edit && !H.drag) draw();
}
const refresh = () => { if (STATE.activePage === 'room') renderPage(); else if (H.edit) draw(); };

/* ---------- 🏆 🏅 🍻 the three things in the study that grow along ---------- */
function openCollection(uid){
  const got = found(uid), name = (findUser(uid) || {}).displayName || '';
  const furn = k => [k.name, `<img src="${ART(k.id)}" alt="">`, got.has(k.id)], thing = id => [FIND_NAMES[id], `<img src="${ART(id)}" alt="">`, got.has(id)];
  const groups = [['🍳 Landelijke keuken', KITCHEN.filter(k => k.drop && k.id.startsWith('l-')).map(furn)], ['☕ Koffiezets', FINDS.filter(id => id.startsWith('koffie')).map(thing)], ['🍽️ Eetkamer (zeldzaam)', KITCHEN.filter(k => k.drop && k.id.startsWith('a-')).map(furn)], ['🚩 Rebellievlag (zeldzaam)', FINDS.filter(id => id.startsWith('vlag')).map(thing)],
    ['🗄️ Dressoirs en kasten', KITCHEN.filter(k => k.drop && k.id.startsWith('d-')).map(furn)],
    ['🖤 Gotisch (zeldzaam)', [[BEDS[4][1], `<img src="${ART('bed5')}" alt="">`, got.has('bed5')], ...KITCHEN.filter(k => k.drop && k.id.startsWith('n-')).map(furn)]],
    ['🪑 Bureaustoel', KITCHEN.filter(k => k.drop && k.id.startsWith('u-')).map(furn)],
    ['🟥 Tapijten', RUGS.filter(x => x[3]).map(([n, label]) => [label, `<img src="${ART('rug' + n)}" alt="">`, got.has('rug' + n)])],
    ['🪵 Vloeren', FLOORS.filter(f => f.drop).map(f => [f.name.replace('✨ ', ''), `<i style="background:${attrSafe(f.css)};background-size:cover"></i>`, got.has('floor-' + f.id)])]];
  const total = groups.reduce((n, g) => n + g[1].length, 0), have = findCount(uid), next = [8, 16].find(x => x > have);
  openModal(`<div class="hs-modal"><h3>🏆 ${uid === me() ? 'Mijn collectie' : 'Collectie van ' + escapeHtml(name)}</h3>
    <p class="hs-sum"><b>${have} van ${total} gevonden</b> · ${next ? `nog ${next - have} tot de kast ${next === 8 ? 'half vol' : 'propvol'} is` : 'de kast is propvol!'}</p>
    <p class="hs-help">Dit valt er te vinden: bij elke quest die je claimt, heb je kans op iets voor je huisje. De vlag en de notenhouten meubels zijn zeldzaam.</p>
    ${groups.map(([title, list]) => `<div class="hs-colgroup"><b>${title}<small>${list.filter(x => x[2]).length} van ${list.length}</small></b><div class="hs-colrow">${list.map(([label, art, ok]) => `<div class="hs-colitem ${ok ? '' : 'hs-locked'}">${art}<span>${ok ? '' : '❔ '}${escapeHtml(label)}</span></div>`).join('')}</div></div>`).join('')}
    <div class="modal-actions"><button type="button" class="btn btn-secondary" onclick="openRoomCollectionModal('${uid}')">📖 Abt-uitrusting</button><button type="button" class="btn btn-primary" onclick="closeModal()">Sluiten</button></div></div>`);
}
function openTrophies(uid){
  const name = (findUser(uid) || {}).displayName || '', have = trophyCount(uid), next = [8, 20].find(x => x > have);
  openModal(`<div class="hs-modal"><h3>🏅 ${uid === me() ? 'Mijn trofeeën' : 'Trofeeën van ' + escapeHtml(name)}</h3>
    <p class="hs-sum"><b>${have} trofeeën</b> · ${next ? `nog ${next - have} tot de plank ${next === 8 ? 'half vol' : 'propvol'} is` : 'de plank is propvol!'}</p>
    <div class="hs-trolist">${TROPHIES(uid).map(([icon, label, v, unit, n, how]) => `<div class="hs-trorow"><span>${icon}</span><div><b>${label}</b><small>${v} ${unit} · ${how}</small></div><em>${n} 🏆</em></div>`).join('')}</div>
    <div class="modal-actions"><button type="button" class="btn btn-primary" onclick="closeModal()">Sluiten</button></div></div>`);
}
function openCoasters(uid){
  const name = (findUser(uid) || {}).displayName || '', p = getBeerMilestoneProgress(uid);
  openModal(`<div class="hs-modal"><h3>🍻 ${uid === me() ? 'Mijn bierviltjes' : 'Bierviltjes van ' + escapeHtml(name)}</h3>
    <p class="hs-sum"><b>${p.earnedCount} van ${p.total} viltjes</b>${p.next ? ` · het volgende bij ${p.next.milestone.xpRequired} Beer XP` : ''}</p>
    <div class="hs-colrow">${p.rows.map((r, i) => `<div class="hs-colitem ${r.earned ? '' : 'hs-locked'}"><img src="${ART('viltje' + (r.earned && i < 7 ? i + 1 : 8))}" alt=""><span>${escapeHtml(r.milestone.title || '')}<br>${r.milestone.xpRequired} XP</span></div>`).join('')}</div>
    <div class="modal-actions"><button type="button" class="btn btn-secondary" onclick="openBeerMilestonesModal('${uid}')">🍺 Brewery Milestones</button><button type="button" class="btn btn-primary" onclick="closeModal()">Sluiten</button></div></div>`);
}

/* ---------- 🎨 decorating: only this room · 3 main buttons · below them only what belongs here ---------- */
const GROUPS = [['kamer', '🎨', 'Kamer'], ['meubels', '🪑', 'Meubels'], ['spullen', '🪴', 'Decoratie']];
const ROOM_CATS = [['muur', 'Muur'], ['vloer', 'Vloer'], ['tapijt', 'Tapijt'], ['raam', 'Raam'], ['gordijn', 'Gordijn']];
const STUFF_CATS = [['planten', 'Planten'], ['lampen', 'Lampen'], ['spiegels', 'Spiegels'], ['wandsier', 'Muurdecoratie'], ['anders', 'Andere decoratie'], ['advent', 'Advent']];
/* what the Decoratie tabs hold: the z- pieces (any room, a few of each) and the things found in quests / the calendar */
const DECO_TABS = { planten: ['z-pilea1', 'z-monstera1', 'z-calathea1', 'z-orchidee1', 'z-bloempot1'], lampen: ['z-lamp1', 'z-booglamp1', 'z-tafellamp1', 'z-hanglamp1', 'z-bollenlamp1', 'z-biljartlamp1', 'z-kroonluchter1'], spiegels: ['z-spiegel1', 'z-spiegel2', 'z-spiegel3'], anders: ['z-kaars1', 'z-bloem1', 'z-wereldbol1', 'z-boekenstapel1', 'z-boeket1', 'z-boekensteun1'] };
const FURN_CATS = {
  living: [['zetel', 'Zetel'], ['salon', 'Salontafel'], ['haard', 'Haard'], ['boom', 'Kerstboom'], ['rek', 'Boekenrek'], ['plank', 'Wandplank']],
  slaapkamer: [['bed', 'Bed'], ['robe', 'Kleerkast'], ['nacht', 'Nachtkastje'], ['plank', 'Wandplank']],
  bureau: [['desk', 'Bureau'], ['bstoel', 'Bureaustoel'], ['collectie', 'Collectie'], ['trofee', 'Trofeeën'], ['bord', 'Bierbord'], ['rek', 'Boekenrek'], ['plank', 'Wandplank']],
  eetkamer: [['tafel', 'Tafel'], ['stoel', 'Stoelen'], ['buffet', 'Pronkkast'], ['laag', 'Dressoir'], ['plank', 'Wandplank']],
  keuken: [['fornuis', 'Fornuis'], ['aanrecht', 'Aanrecht'], ['koelkast', 'Koelkast'], ['spoel', 'Spoelbak'], ['hang', 'Hangkast'], ['oven', 'Ovenkast'], ['zit', 'Zithoek'], ['tafel', 'Tafel'], ['stoel', 'Stoelen']],
};
const FILLS = { collectie: 'Vult zich vanzelf met alles wat je in quests vindt.', trofee: 'Vult zich vanzelf met je trofeeën.', bord: 'Je bierviltjes komen er vanzelf op.' };
const catsOf = (room, group) => (group === 'kamer' ? ROOM_CATS : group === 'spullen' ? STUFF_CATS : FURN_CATS[room]).filter(c => (c[0] !== 'boom' || xmasActive()) && (c[0] !== 'spiegels' || room === 'slaapkamer'));
const furnList = (room, kind) => SETS[room].flatMap(([p, , kinds]) => KITCHEN.filter(k => k.id.startsWith(p + '-') && (!kinds || kinds.includes(kindOf(k.id)) || kinds.includes(k.id)))).filter(k => kindOf(k.id) === kind);
/* a tile; what is not yours yet cannot be chosen, and is left out while "only what you have" is on */
function tiles(list, title){
  let html = '';
  list.forEach(t => {
    const locked = !!t.lock && !t.on;
    if (locked){ H.locked++; if (H.mine) return; }
    const note = [locked ? t.lock : '', t.note].filter(Boolean).join(' · ');
    html += `<button type="button" class="hs-tile ${t.on ? 'hs-on' : ''} ${locked ? 'hs-locked' : ''}" ${locked ? 'disabled' : t.attr}>${t.art}<span>${t.name}</span>${note ? `<small>${note}</small>` : ''}</button>`;
  });
  return html ? `${title ? `<div class="hs-sub">${title}</div>` : ''}<div class="hs-tiles">${html}</div>` : '';
}
const pv = src => `<img class="hs-pvimg" src="${src}" alt="">`;
const none = '<span class="hs-none">🚫</span>';
const act = (name, v) => `data-ed="${name}" data-v="${v}"`;
function catIcon(home, room, key){
  const uid = me(), r = home.rooms[room], img = src => `<img src="${src}" alt="">`, w = winClean(r.win);
  if (key === 'muur'){ const x = ROOM_WALLS.find(v => v.id === r.wall); return `<i class="${x.id === 'classic' ? 'hs-classic' : ''}" style="${attrSafe(roomWallCss(x, 'px', 3))}"></i>`; }
  if (key === 'vloer') return `<i style="background:${attrSafe(FLOORS.find(f => f.id === r.floor).css)}"></i>`;
  if (key === 'tapijt') return img(ART('rug' + (r.rug || 3)));
  if (key === 'raam') return winSvg({ ...w, g: 'geen' }, 1);
  if (key === 'gordijn') return winSvg({ ...w, g: w.g === 'geen' ? 'zij' : w.g }, 1);
  if (key === 'zetel') return img(sofaSrc(home.sofa));
  if (key === 'haard') return img(ART('haard' + (home.haard || 1)));
  if (key === 'bed') return img(ART('bed' + (home.bed || 1)));
  if (key === 'boom') return xtSvg(xtSaved(uid));
  if (key === 'desk') return img(FURNITURE_IMAGES[deskId(uid, home)] || FURNITURE_IMAGES.desk1);
  if (key === 'advent') return img(ART('doos-' + (/atti/i.test((findUser(uid) || {}).displayName || '') ? 'atti' : 'gewoon')));
  if (key === 'wandsier'){ const x = myPhotos(uid)[0]; return x ? thingArt(x, uid) : img(ART('vlag1')); }
  if (DECO_TABS[key]) return img(ART(DECO_TABS[key][0]));
  const list = furnList(room, key), placed = r.items.find(i => list.some(k => k.id === i.id));
  return img(furnPic(uid, placed ? placed.id : list[0].id));
}
/* which window are you busy with: the first, the second (from level 20), or add one */
function winPicker(r, uid, wk){
  const can = levelOf(uid) >= WIN2_LEVEL;
  if (!r.win2) return can ? `<p><button type="button" class="hs-pill" ${act('winadd', 1)}>➕ Tweede raam erbij</button></p>` : `<p class="hs-help">🔒 Vanaf level ${WIN2_LEVEL} kun je een tweede raam in een kamer hangen.</p>`;
  return `<div class="hs-dots" style="margin-bottom:10px">${[1, 2].map(k => `<button type="button" class="hs-tab ${wk === k ? 'hs-on' : ''}" ${act('winno', k)}>Raam ${k}</button>`).join('')}<button type="button" class="hs-tab" ${act('windel', 1)}>🗑️ Tweede raam weg</button></div>`;
}
function catBody(home, room){
  const uid = me(), r = home.rooms[room], wk = H.winNo === 2 && r.win2 ? 2 : 1, w = winClean(r[WK[wk][0]]), tab = H.tab, used = placedIds(home), help = text => `<p class="hs-help">${text}</p>`;
  const has = id => r.items.some(i => i.id === id);
  if (tab === 'muur') return `<div class="hs-dots" style="margin-bottom:10px">${[['verf', '🖌️ Verf'], ['behang', '🧻 Behang']].map(([k, n]) => `<button type="button" class="hs-tab ${H.wallTab === k ? 'hs-on' : ''}" ${act('walltab', k)}>${n}</button>`).join('')}</div>`
    + tiles(wallsOf(H.wallTab).map(x => ({ attr: act('wall', x.id), on: r.wall === x.id, art: `<i class="${x.id === 'classic' ? 'hs-classic' : ''}" style="${attrSafe(roomWallCss(x, 'px', 3))}"></i>`, name: x.name, lock: levelLock(uid, x.minLevel) })));
  if (tab === 'raam') return winPicker(r, uid, wk) + help('Sleep het raam in de kamer om het te verplaatsen. De hoge schuiframen staan op de vloer en schuiven alleen opzij.') + `<p><button type="button" class="hs-pill" ${act('winreset', 1)}>↩️ Terug naar de standaardplek</button></p>` + tiles(WIN_TYPES.map(t => ({ attr: act('wint', t.id), on: w.t === t.id, art: `<span class="hs-pv">${winSvg({ ...w, t: t.id, g: 'geen' }, winRatio(t))}</span>`, name: t.name, lock: levelLock(uid, t.minLevel) })));
  if (tab === 'gordijn'){
    let out = winPicker(r, uid, wk) + tiles(WIN_CURTAINS.map(g => ({ attr: act('wing', g.id), on: w.g === g.id, art: `<span class="hs-pv">${winSvg({ ...w, g: g.id }, .62)}</span>`, name: g.name, lock: levelLock(uid, g.minLevel) })));
    if (w.g !== 'geen'){
      const colors = WIN_COLORS.map(c => { const locked = !!levelLock(uid, c.minLevel) && w.c !== c.id; if (locked){ H.locked++; if (H.mine) return ''; }
        return `<button type="button" class="hs-sw ${w.c === c.id ? 'hs-on' : ''} ${locked ? 'hs-locked' : ''}" style="${c.art ? `background:${c.c} url('data:image/svg+xml,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 20 20">${c.art}</svg>`).replace(/'/g, '%27')}')` : `background:${c.c}`}" title="${c.name}${locked ? ' (level ' + c.minLevel + ')' : ''}" aria-label="${c.name}" ${locked ? 'disabled' : act('winc', c.id)}></button>`; }).join('');
      out += `<div class="hs-sub">Kleur</div><div class="hs-dots">${colors}</div><div class="hs-sub">Hoe ver dicht</div><div class="hs-dots">${WIN_STANDS.map(([k, n]) => `<button type="button" class="hs-tab ${w.s === k ? 'hs-on' : ''}" ${act('wins', k)}>${n}</button>`).join('')}</div>`;
    }
    return out;
  }
  if (tab === 'vloer') return tiles(FLOORS.map(f => ({ attr: act('floor', f.id), on: r.floor === f.id, art: `<i style="background:${attrSafe(f.css)}"></i>`, name: f.name, lock: floorLock(uid, f) })));
  if (tab === 'tapijt') return help('Kies een tapijt en sleep het waar je wil.') + RUG_GROUPS.map(([title, list]) => tiles(list.map(i => { const [n, name] = RUGS[i];
    return { attr: act('rug', n), on: r.rug === n && (!n || has('rug')), art: n ? pv(ART('rug' + n)) : none, name, lock: rugLock(uid, n) }; }), title)).join('');
  if (tab === 'zetel') return help('Kies je zetel en sleep hem waar je wil.') + tiles(SOFAS.map(([n, name, lv]) => ({ attr: act('sofa', n), on: home.sofa === n && has('sofa'), art: pv(sofaSrc(n)), name, lock: levelLock(uid, lv) })));
  if (tab === 'haard') return tiles([{ attr: act('haard', 0), on: !home.haard, art: none, name: 'Geen haard', lock: '' }, ...HAARDEN.map(([n, name, lv]) => ({ attr: act('haard', n), on: home.haard === n, art: pv(ART('haard' + n)), name, lock: levelLock(uid, lv) }))]);
  if (tab === 'bed') return help('Kies je bed en sleep het waar je wil.') + tiles([{ attr: act('bed', 0), on: !home.bed, art: none, name: 'Geen bed', lock: '' },
    ...BEDS.filter(b => b[0] !== 4 || adOwned(uid).includes('bed')).map(([n, name, lv, , drop]) => ({ attr: act('bed', n), on: home.bed === n, art: pv(ART('bed' + n)), name, lock: n === 4 ? '' : drop ? (found(uid).has('bed' + n) ? '' : '🎁 uit quests') : levelLock(uid, lv) }))]);
  if (tab === 'boom') return `${has('boom') ? '' : `<p style="margin:0 0 10px"><button type="button" class="hs-pill" ${act('boomback', 1)}>🎄 Boom terugzetten</button></p>`}
    <p class="hs-help">Je lichtjes, ballen en piek kies je bij je boom. De anderen kunnen je er hun ster voor geven.</p><p><button type="button" class="hs-pill hs-xmas" ${act('treeopen', 1)}>🎄 Versier je boom</button></p>`;
  if (tab === 'desk') return help('Kies je bureau. Tik buiten het inrichten op je bureau om je titel te kiezen.')
    + tiles([...DESK_LEVELS.filter(d => FURNITURE_IMAGES[d.id]).map(d => ({ attr: act('desk', d.id), on: has('desk') && deskId(uid, home) === d.id, art: pv(FURNITURE_IMAGES[d.id]), name: d.name, lock: levelLock(uid, d.minLevel) })),
      ...(APP_DATA.roomFurnitureItems || []).filter(x => x.slot === 'desk' && !x.isStarter && FURNITURE_IMAGES[x.id]).map(x => ({ attr: act('desk', x.id), on: has('desk') && deskId(uid, home) === x.id, art: pv(FURNITURE_IMAGES[x.id]), name: x.name, lock: roomFurnitureOwned(x.id) ? '' : '🎁 uit quests' }))])
    + `<p style="margin:12px 0 0"><button type="button" class="hs-pill" ${act('title', 1)}>🪪 Kies je titel</button></p>`;
  const furnTiles = ids => ids.map(id => { const k = furnOf(id), n = r.items.filter(i => i.id === id).length;
    return { attr: act('furn', id), on: !!n, art: pv(ART(id)), name: k.name, lock: furnLock(uid, k), note: n ? `✓ ${n}×` : '' }; });
  const thingTiles = (ids, lockText) => ids.map(id => ({ attr: act('thing', id), on: used.has(id), art: `<span class="hs-pv">${thingArt(id, uid)}</span>`, name: thingName(id), lock: AD_PHOTOS.includes(id) || found(uid).has(id) ? '' : lockText(id), note: used.has(id) ? '✓' : '' }));
  if (tab === 'planten') return help('Zet ze in elke kamer en sleep ze waar je wil: op de vloer, op een plank, op een kast of een dressoir. Je mag er een paar van elk zetten.') + tiles(furnTiles(DECO_TABS.planten));
  if (tab === 'lampen') return help('Lampen voor in elke kamer. De tafellamp past op een tafel, kast of plank. De hang- en plafondlampen hangen aan het plafond en schuiven alleen opzij. Kies met Voor en Achter of een lamp voor of achter andere spullen staat.') + tiles(furnTiles(DECO_TABS.lampen));
  if (tab === 'spiegels') return help('Een spiegel voor in je slaapkamer. De passpiegel staat op de vloer, de andere twee hang je aan de muur.') + tiles(furnTiles(DECO_TABS.spiegels));
  if (tab === 'wandsier'){
    const frames = myPhotos(uid), flags = FINDS.filter(id => id.startsWith('vlag'));
    return help('Hang ze aan de muur of zet ze op een kast. Fotokaders kom je tegen in de adventskalender, de vlag is een zeldzame vondst van de Rebellion Quests.')
      + (frames.length ? `<h5 class="hs-sub">🖼️ Fotokaders</h5>` + tiles(thingTiles(frames, () => '')) : '')
      + `<h5 class="hs-sub">🚩 Vlag</h5>` + tiles(thingTiles(flags, () => '🚩 zeldzaam, uit Rebellion'));
  }
  if (tab === 'anders') return help('Kaarsen, droogbloemen en wat je nog vindt: zet ze waar je wil, ook op een plank of een kast.') + tiles(furnTiles(DECO_TABS.anders))
    + `<h5 class="hs-sub">☕ Koffiezets (uit quests)</h5>` + tiles(thingTiles(FINDS.filter(id => id.startsWith('koffie')), () => '🎁 uit quests'))
    + (SANTA_THINGS.some(id => found(uid).has(id)) ? `<h5 class="hs-sub">🎅 Van je Secret Santa</h5>` + tiles(thingTiles(SANTA_THINGS.filter(id => found(uid).has(id)), () => '')) : '');
  if (tab === 'advent'){
    const things = boxThings(uid, home);
    return help('Tik op iets om het te zetten en sleep het waar je wil.') + `<div class="hs-box">${things.map(ref => `<button type="button" class="hs-boxthing" ${act('add', ref)} title="${escapeHtml(thingName(ref))}" aria-label="${escapeHtml(thingName(ref))} plaatsen">${thingArt(ref, uid)}</button>`).join('') || `<span class="hs-empty">${adOwned(uid).length ? 'Alles staat ergens in huis.' : 'Open deurtjes in de adventskalender en je doos vult zich.'}</span>`}</div>`
      + (myLetter() && adOwned(uid).some(x => x.startsWith('gift_')) ? `<p style="margin:10px 0 0"><button type="button" class="hs-pill" ${act('letter', 1)}>💌 Briefje bij mijn cadeau</button></p>` : '');
  }
  const list = furnList(room, tab), max = list[0].max;
  return help(FILLS[tab] || (max ? `Tik om te zetten, sleep om te schuiven. Je mag er ${max} zetten.` : 'Tik om te zetten, sleep om te schuiven.'))
    + tiles(list.map(k => { const n = r.items.filter(i => i.id === k.id).length;
      return { attr: act('furn', k.id), on: !!n, art: pv(furnPic(uid, k.id)), name: k.name, lock: furnLock(uid, k), note: n ? (k.max ? `✓ ${n}×` : '✓ staat er') : '' }; }));
}
function lightsPanel(home, room){
  const L = home.rooms[room].lights, many = (key, list) => list.map(([v, text, color]) => `<button type="button" class="hs-tab ${(Array.isArray(L[key]) ? L[key].includes(v) : L[key] === v) ? 'hs-on' : ''}" data-ed="lg" data-k="${key}" data-v="${v}">${color ? `<i style="background:${color}"></i>` : ''}${text}</button>`).join('');
  const places = LG_ROOMS[room], all = places.every(p => L.plekken.includes(p));
  return `<div class="hs-panel"><div class="hs-top">${roomPick(room)}<button type="button" class="hs-pill hs-done" ${act('done', 1)}>✓ Klaar</button></div>
    <div class="hs-body" data-key="${room}-lights"><h4 class="hs-lgtitle">✨ Kerstlichtjes</h4><div class="hs-xrow"><b>Waar hangen ze? (meerdere mag)</b><div class="hs-dots">${many('plekken', places.map(p => [p, LG_PLACES[p][0]]))}<button type="button" class="hs-tab" data-ed="lg" data-k="plekken" data-v="*">${all ? 'Alles weg' : 'Overal!'}</button></div></div>
      <div class="hs-xrow"><b>Hoeveel?</b><div class="hs-dots">${many('aantal', LG_AMOUNT.map(a => [a[0], a[1]]))}</div></div>
      <div class="hs-xrow"><b>Welke kleuren? (meerdere mag)</b><div class="hs-dots">${many('kleuren', Object.entries(XL_COLORS).map(([k, [text, color]]) => [k, text, color]))}</div></div>
      <div class="hs-xrow"><b>Hoe flikkeren ze?</b><div class="hs-dots">${many('stijl', LG_STYLES)}</div></div>
      <div class="hs-dots"><button type="button" class="hs-pill" ${act('lgall', 1)}>🏠 Zo in elke kamer</button></div></div></div>`;
}
function roomPick(room){
  const ids = Object.keys(ROOMS), n = ids.indexOf(room), step = d => ids[(n + d + ids.length) % ids.length];
  const arrow = (d, label, sign) => `<button type="button" class="hs-arrow" data-ed="go" data-v="${step(d)}" aria-label="${label}: ${ROOMS[step(d)].name}" title="${ROOMS[step(d)].name}">${sign}</button>`;
  return `<div class="hs-roompick">${arrow(-1, 'Vorige kamer', '‹')}<h4>${ROOMS[room].icon} ${ROOMS[room].name}</h4>${arrow(1, 'Volgende kamer', '›')}</div>`;
}
function editPanel(home, room){
  if (!catsOf(room, H.group).some(c => c[0] === H.tab)) H.tab = catsOf(room, H.group)[0][0];
  const cats = catsOf(room, H.group), label = cats.find(c => c[0] === H.tab)[1];
  H.locked = 0;
  let body = catBody(home, room);
  const locked = H.locked;
  if (H.mine && locked) body += `${/hs-tile/.test(body) ? '' : '<p class="hs-help">Hier heb je nog niets van.</p>'}<button type="button" class="hs-more" ${act('more', 1)}>🔒 Nog ${locked} te verdienen · bekijk ze</button>`;
  return `<div class="hs-panel"><div class="hs-top">${roomPick(room)}<button type="button" class="hs-pill hs-done" ${act('done', 1)}>✓ Klaar</button></div>
    <div class="hs-groups">${GROUPS.map(([k, icon, name]) => `<button type="button" class="hs-group ${H.group === k ? 'hs-on' : ''}" ${act('group', k)}>${icon} ${name}</button>`).join('')}</div>
    <div class="hs-cats">${cats.map(([k, name]) => `<button type="button" class="hs-cat ${H.tab === k ? 'hs-on' : ''}" ${act('tab', k)}><span>${catIcon(home, room, k)}</span>${name}</button>`).join('')}</div>
    <div class="hs-cathead"><b>${label}</b>${locked ? `<label><input type="checkbox" data-ed="mine" ${H.mine ? 'checked' : ''}> Alleen wat je hebt</label>` : ''}</div>
    <div class="hs-body" data-key="${room}-${H.tab}">${body}</div></div>`;
}
/* the editor lies over the whole app, so nothing that reloads underneath can disturb it */
function draw(){
  if (!H.edit) return;
  let el = document.getElementById('hs-editor');
  if (!el){ el = document.createElement('div'); el.id = 'hs-editor'; el.className = 'hs'; document.body.appendChild(el); document.body.classList.add('hs-lock'); }
  const home = draft(), room = H.view, old = el.querySelector('.hs-body'), key = room + '-' + (H.edit === 'lights' ? 'lights' : H.tab), top = old && old.dataset.key === key ? old.scrollTop : 0;
  const o = H.edit === 'lights' ? { quiet: true } : { edit: true };
  el.innerHTML = `<div class="hs-editor"><div class="hs-stage"><div class="hs-frame">${sceneHtml(me(), home, room, o)}</div></div>${H.edit === 'lights' ? lightsPanel(home, room) : editPanel(home, room)}</div>`;
  const body = el.querySelector('.hs-body'); if (body) body.scrollTop = top;
  placeTools();
}
function openEditor(kind, group, tab){
  if (!me()) return;
  if (H.host !== me()){ ROOM_STATE.viewedUserId = me(); H.host = me(); H.view = 'house'; }
  if (H.view === 'house') H.view = homeOf(me()).where;
  H.edit = kind; H.sel = null;
  if (group){ H.group = group; H.tab = tab; }
  H.wallTab = (ROOM_WALLS.find(w => w.id === draft().rooms[H.view].wall) || {}).type || 'verf';
  draw();
  mailAlert(); adRenderTab();
}
function closeEditor(){
  H.edit = null; H.sel = null;
  const el = document.getElementById('hs-editor'); if (el) el.remove();
  document.body.classList.remove('hs-lock');
  if (H.dirty) flush(); else if (!H.saving) H.draft = null;
  if (STATE.activePage === 'room') renderPage();
  mailAlert(); adRenderTab();
}
/* the buttons float right at the thing you selected, in the room itself */
function placeTools(){
  const el = document.getElementById('hs-editor'); if (!el) return;
  el.querySelectorAll('.hs-float').forEach(t => t.remove());
  const item = H.edit === 'edit' && el.querySelector('.hs-editing .hs-item.hs-sel');
  if (!item) return;
  const sc = item.closest('.hs-scene'), it = draft().rooms[H.view].items[H.sel];
  if (!it) return;
  sc.insertAdjacentHTML('beforeend', `<div class="hs-float"><button type="button" ${act('tool', 'small')} aria-label="Kleiner" title="Kleiner">➖</button><button type="button" ${act('tool', 'big')} aria-label="Groter" title="Groter">➕</button>${it.id === 'boom' || it.id === 'desk' ? '' : `<button type="button" ${act('tool', 'flip')} aria-label="Spiegelen" title="Spiegelen">⇋</button>`}${isDeco(it.id) ? `<button type="button" class="${it.o === 'v' ? 'on' : ''}" ${act('tool', 'front')} title="Zet het voor de andere spullen">⬆️ Voor</button><button type="button" class="${it.o === 'a' ? 'on' : ''}" ${act('tool', 'behind')} title="Zet het achter de andere spullen">⬇️ Achter</button>` : ''}<button type="button" class="hs-weg" ${act('tool', 'back')}>${isThing(it.id) ? '📦 In de doos' : '🗑️ Weg'}</button></div>`);
  const tools = sc.lastElementChild, s = sc.getBoundingClientRect(), i = item.getBoundingClientRect(), w = tools.offsetWidth, ht = tools.offsetHeight;
  let top = i.top - s.top - ht - 8;                                                  // above it, else under it, else on top of it
  if (top < 4) top = i.bottom - s.top + 8 + ht <= s.height - 4 ? i.bottom - s.top + 8 : Math.max(4, i.top - s.top + 8);
  tools.style.top = Math.min(top, s.height - ht - 4) + 'px';
  tools.style.left = Math.max(4, Math.min(s.width - w - 4, (i.left + i.right) / 2 - s.left - w / 2)) + 'px';
  item.querySelectorAll('img').forEach(img => { if (!img.complete) img.addEventListener('load', placeTools, { once: true }); });
}
addEventListener('resize', placeTools);
/* puts a fixed sort of thing back when it was taken away; gives its place in the list */
function ensure(home, room, id, x, y){
  const items = home.rooms[room].items, i = items.findIndex(v => v.id === id);
  return i >= 0 ? i : items.push(place(id, x, y)) - 1;
}
/* only one of these in the whole house: put it here, wherever it was */
function onlyHere(home, room, id){ for (const r in home.rooms) if (r !== room) home.rooms[r].items = home.rooms[r].items.filter(i => i.id !== id); }
function putFurniture(home, room, id){
  const k = furnOf(id), items = home.rooms[room].items;
  let i = items.findIndex(x => x.id === k.id);
  const same = x => furnOf(x.id) && kindOf(x.id) === kindOf(k.id) && !['boom', 'sofa', 'rug', 'slaapbed'].includes(x.id);
  if (k.max){                                              // chairs and the like: a few, in any mix
    if (items.filter(same).length < k.max) i = -1; else toast(`Er staan er al ${k.max}: zet er eerst een weg`);
  } else if (i < 0){                                       // the same sort of thing swaps places
    const prev = items.findIndex(same);
    if (prev >= 0){ items[prev].id = k.id; i = prev; }
  }
  if (i < 0){                                              // a second one gets a free spot, not on top of the first
    const kind = kindOf(k.id), taken = x => k.max && items.some(o => same(o) && Math.abs(o.x - x) < 6);
    const spots = [...(room === 'bureau' && kind === 'rek' ? [32] : []), k.at[0], ...({ plank: [79, 22, 60, 36], hang: [31, 70], laag: [47, 76], buffet: [16, 84], nacht: [93, 49], rek: [66, 36] }[kind] || [46, 70, 34, 82])];
    i = items.push(place(k.id, spots.find(v => !taken(v)) || k.at[0], k.at[1])) - 1;
  }
  return i;
}
const toast = text => showQuestToast(`<span>${escapeHtml(text)}</span>`);
/* one choice in the editor */
function edit(name, v, el){
  const home = draft(), room = H.view, r = home.rooms[room], uid = me();
  if (name === 'done') return closeEditor();
  if (name === 'go'){ H.view = v; H.sel = null; H.wallTab = (ROOM_WALLS.find(w => w.id === home.rooms[v].wall) || {}).type || 'verf'; return draw(); }
  if (name === 'group'){ H.group = v; H.tab = null; return draw(); }
  if (name === 'tab'){ H.tab = v; return draw(); }
  if (name === 'walltab'){ H.wallTab = v; return draw(); }
  if (name === 'mine'){ H.mine = el.checked; return draw(); }
  if (name === 'more'){ H.mine = false; return draw(); }
  if (name === 'letter') return openGiftLetter();
  if (name === 'title') return flush().then(() => openRoomDeskModal('title'));
  if (name === 'treeopen') return openXmasTree(uid);
  const n = +v;
  if (name === 'wall') r.wall = v;
  else if (name === 'floor') r.floor = v;
  else if (name === 'winno'){ H.winNo = +v === 2 && r.win2 ? 2 : 1; return draw(); }
  else if (name === 'winadd'){
    if (levelOf(uid) < WIN2_LEVEL || r.win2) return;
    r.win2 = winClean(r.win); H.winNo = 2; delete r.wx2; delete r.wy2;
    toast('Je hebt nu een tweede raam. Sleep het naar de plek die je wil.');
  }
  else if (name === 'windel'){ delete r.win2; delete r.wx2; delete r.wy2; H.winNo = 1; }
  else if (name === 'winreset'){ const k = H.winNo === 2 && r.win2 ? 2 : 1; delete r[WK[k][1]]; delete r[WK[k][2]]; }
  else if (name === 'wint' || name === 'wing' || name === 'winc' || name === 'wins'){ const wn = WK[H.winNo === 2 && r.win2 ? 2 : 1][0]; r[wn] = winClean({ ...winClean(r[wn]), [name.slice(3)]: v }); }
  else if (name === 'rug'){ r.rug = n; H.sel = n ? ensure(home, room, 'rug', RUG_AT[room][0], 98.5) : null; }
  else if (name === 'sofa'){ home.sofa = n; H.sel = ensure(home, room, 'sofa', SOFA.at[0], SOFA.at[1]); }
  else if (name === 'haard') home.haard = n;
  else if (name === 'bed'){
    home.bed = n;
    if (n) H.sel = ensure(home, room, 'slaapbed', MYBED.at[0], MYBED.at[1]);
    else { r.items = r.items.filter(i => i.id !== 'slaapbed'); H.sel = null; }
  }
  else if (name === 'boomback'){ onlyHere(home, room, 'boom'); H.sel = ensure(home, room, 'boom', TREE.at[0], TREE.at[1]); }
  else if (name === 'desk'){ home.desk = v; onlyHere(home, room, 'desk'); H.sel = ensure(home, room, 'desk', 50.5, 99); }
  else if (name === 'deco'){ home.deco = v; onlyHere(home, room, 'deco'); H.sel = ensure(home, room, 'deco', 33, 96); }
  else if (name === 'furn'){
    const k = furnOf(v); if (!k || furnLock(uid, k) || (k.rooms && !k.rooms.includes(room))) return;
    H.sel = putFurniture(home, room, v);
  }
  else if (name === 'add'){
    if (placedIds(home).has(v)) return;
    const wall = AD_PHOTOS.includes(v) && (SPOTS.frame.find(([x, y]) => !r.items.some(o => isThing(o.id) && Math.abs(o.x - x) < 9 && Math.abs(o.y - y) < 14)) || SPOTS.frame[0]);
    r.items.push(wall ? place(v, wall[0], wall[1]) : place(v, 30 + (r.items.length % 5) * 11, 82)); H.sel = r.items.length - 1;
  }
  else if (name === 'thing'){                       // one of each: choose it again to select it, in whatever room it is
    const where = Object.entries(home.rooms).find(([, x]) => x.items.some(i => i.id === v));
    if (where && where[0] !== room){ toast(`Dit staat al in: ${ROOMS[where[0]].name}`); return; }
    let i = r.items.findIndex(x => x.id === v);
    if (i < 0){
      const spots = SPOTS[v.startsWith('koffie') ? 'koffie' : v.startsWith('vlag') ? 'vlag' : 'frame'];
      const spot = spots.find(([x, y]) => !r.items.some(o => isThing(o.id) && Math.abs(o.x - x) < 9 && Math.abs(o.y - y) < 14)) || spots[0];
      i = r.items.push(place(v, spot[0], spot[1])) - 1;
    }
    H.sel = i;
  }
  else if (name === 'tool'){
    const it = r.items[H.sel]; if (!it) return;
    const big = furnOf(it.id) || it.id === 'desk' || it.id === 'deco' ? [.15, 1.6, .7] : [.25, 3, .6];
    if (v === 'big') it.s = +Math.min(big[1], it.s + big[0]).toFixed(2);
    if (v === 'small') it.s = +Math.max(big[2], it.s - big[0]).toFixed(2);
    if (v === 'flip') it.f *= -1;
    if ((v === 'front' || v === 'behind') && isDeco(it.id)){ const o = v === 'front' ? 'v' : 'a'; if (it.o === o) delete it.o; else it.o = o; }   // tap again: back to automatic
    if (v === 'back'){
      const thing = isThing(it.id);
      if (it.id === 'rug') r.rug = 0;
      if (it.id === 'slaapbed') home.bed = 0;
      r.items.splice(H.sel, 1); H.sel = null;
      toast(thing ? 'Terug in de doos.' : 'Weggehaald. Je kunt het altijd opnieuw kiezen.');
    }
  }
  else if (name === 'lg'){
    const L = { ...r.lights }, key = el.dataset.k, places = LG_ROOMS[room];
    if (v === '*') L.plekken = places.every(p => L.plekken.includes(p)) ? [] : [...places];
    else if (Array.isArray(L[key])) L[key] = L[key].includes(v) ? L[key].filter(x => x !== v) : [...L[key], v];
    else L[key] = v;
    r.lights = L;
  }
  else if (name === 'lgall'){                       // amount, colours and flicker everywhere; spots a room does not have are skipped
    const L = r.lights;
    for (const id in ROOMS){ const t = home.rooms[id]; t.lights = { ...L, plekken: LG_ROOMS[id].filter(p => L.plekken.includes(p) || (!LG_ROOMS[room].includes(p) && t.lights.plekken.includes(p))), kleuren: [...L.kleuren] }; }
    toast('✨ Zo hangen je lichtjes nu in elke kamer');
  }
  else return;
  schedule(); draw();
}
/* one tap in the house itself */
function go(room){
  H.view = room;
  if (room !== 'house' && own()){
    if (homeOf(me()).where !== room){
      H.where = room; H.walk = true;
      if (loadoutOf(me()).house || H.draft){ draft().where = room; schedule(2500); }
    }
  }
  renderPage();
  window.scrollTo(0, 0);
}
function action(name, el){
  const uid = H.host, mine = own();
  if (name === 'room') return go(el.dataset.roomId);
  if (name === 'edit') return openEditor('edit');
  if (name === 'lights') return openEditor('lights');
  if (name === 'window') return openEditor('edit', 'kamer', 'raam');
  if (name === 'box') return openEditor('edit', 'spullen', 'advent');
  if (name === 'notyours') return toast('Dit is niet jouw doos 😉');
  if (name === 'mail') return mine ? openMailbox() : toast('🔒 Post is privé');
  if (name === 'letter') return openGiftLetter();
  if (name === 'tree') return openXmasTree(uid);
  if (name === 'ssgift') return typeof ssGiftClick === 'function' ? ssGiftClick() : undefined;
  if (name === 'wardrobe') return openRoomWardrobeModal(uid);
  if (name === 'desk') return openRoomDeskModal('title');
  if (name === 'progress') return openRoomProgressModal(uid);
  if (name === 'inventory') return openRoomInventoryModal(uid);
  if (name === 'kroniek') return openKroniek();
  if (name === 'collection') return openCollection(uid);
  if (name === 'trophies') return openTrophies(uid);
  if (name === 'coasters') return openCoasters(uid);
  if (name === 'pet') return openRoomCompanionModal(uid);
  if (name === 'fridge') return goToPage('taproom');
}
document.addEventListener('click', e => {
  const ed = e.target.closest && e.target.closest('#hs-editor [data-ed]');
  if (ed){ edit(ed.dataset.ed, ed.dataset.v, ed); return; }
  const el = e.target.closest && e.target.closest('.hs-page [data-hs]');
  if (el) action(el.dataset.hs, el);
});
document.addEventListener('keydown', e => {
  if ((e.key === 'Enter' || e.key === ' ') && e.target.matches && e.target.matches('.hs-page [data-hs]:not(button)')){ e.preventDefault(); action(e.target.dataset.hs, e.target); }
  if (e.key === 'Escape' && H.edit && !document.querySelector('#modal-root .modal-overlay')) closeEditor();
});
/* the window slides around the wall (or only along the floor, for the tall ones) */
function dragWindow(e, el){
  e.preventDefault();
  const room = H.view, r = draft().rooms[room], k = +el.dataset.w === 2 && r.win2 ? 2 : 1, [, wx, wy] = WK[k], box = el.closest('.hs-scene').getBoundingClientRect(), sp = winSpot(r, room, k), sx = e.clientX, sy = e.clientY;
  let moved = false;
  H.sel = null; H.winNo = k; document.querySelectorAll('.hs-float').forEach(t => t.remove()); H.drag = true;
  const move = ev => {
    if (!moved && Math.hypot(ev.clientX - sx, ev.clientY - sy) < 4) return;
    moved = true; el.classList.add('hs-wdrag');
    r[wx] = +clamp(sp.x + (ev.clientX - sx) / box.width * 100, sp.wd / 2 + 1, 99 - sp.wd / 2).toFixed(1);
    if (!sp.floor) r[wy] = +clamp(sp.bottom + (ev.clientY - sy) / box.width * 100, sp.ht + 2, FLOOR_Y - 3).toFixed(1);
    const now = winSpot(r, room, k);
    el.style.left = now.x + '%'; el.style.top = (now.bottom - now.ht).toFixed(1) + 'cqw';
  };
  const up = () => {
    removeEventListener('pointermove', move); removeEventListener('pointerup', up); removeEventListener('pointercancel', up);
    setTimeout(() => { H.drag = false; if (moved) schedule(); draw(); }, 0);
  };
  addEventListener('pointermove', move); addEventListener('pointerup', up); addEventListener('pointercancel', up);
}
/* dragging with a mouse or a finger */
document.addEventListener('pointerdown', e => {
  if (!H.edit || !e.target.closest || e.target.closest('.hs-float')) return;
  const wEl = e.target.closest('#hs-editor .hs-editing .hs-wmove');
  if (wEl && !e.target.closest('#hs-editor .hs-editing .hs-item')){ dragWindow(e, wEl); return; }
  const el = e.target.closest('#hs-editor .hs-editing .hs-item');
  if (!el){ if (H.sel !== null && e.target.closest('#hs-editor .hs-editing')){ H.sel = null; draw(); } return; }
  e.preventDefault();
  const box = el.closest('.hs-scene').getBoundingClientRect(), i = +el.dataset.i, room = H.view, it = draft().rooms[room].items[i];
  if (!it) return;
  const furn = !!furnOf(it.id) || it.id === 'desk' || it.id === 'deco', sx = e.clientX, sy = e.clientY, ox = it.x, oy = it.y;
  let moved = false;
  H.drag = true;
  const move = ev => {                                      // it moves along with the finger, from where you grabbed it
    if (!moved && Math.hypot(ev.clientX - sx, ev.clientY - sy) < 4) return;
    moved = true;
    document.querySelectorAll('.hs-float').forEach(t => t.remove());
    const rug = it.id === 'rug', wall = furn && furnOf(it.id) && furnOf(it.id).wall;
    it.x = +clamp(ox + (ev.clientX - sx) / box.width * 100, 3, 97).toFixed(2);
    const deco = isDeco(it.id);
    const ceil = !!(furnOf(it.id) || {}).ceil;
    it.y = ceil ? 0 : +clamp(oy + (ev.clientY - sy) / box.height * 100, wall ? 20 : rug ? 82 : deco ? 14 : furn ? 72 : 4, wall ? 70 : rug ? 100 : furn ? 99 : 96).toFixed(2);
    el.style.left = it.x + '%'; el.style.top = it.y + '%';
    if (deco) el.style.zIndex = decoLayer(room, it); else if (furn && !rug && !wall) el.style.zIndex = furnZ(room, it.y);
  };
  const up = () => {
    removeEventListener('pointermove', move); removeEventListener('pointerup', up); removeEventListener('pointercancel', up);
    H.sel = i; setTimeout(() => { H.drag = false; if (moved) schedule(); draw(); }, 0);
  };
  addEventListener('pointermove', move); addEventListener('pointerup', up); addEventListener('pointercancel', up);
});

return {
  page,
  editing: () => !!H.edit,
  /* coming in through the app: start outside, at the front door */
  enter: uid => { H.host = uid || me(); H.view = 'house'; if (H.edit) closeEditor(); },
  leave: () => { if (H.edit) closeEditor(); },
  openBox: () => { goToRoom(me()); openEditor('edit', 'spullen', 'advent'); },
  announceFinds,
  _debug: { H, F, homeOf, freshHome, cleanHome, flush },
};
})();
