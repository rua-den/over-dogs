/* Owner-selected static portraits (Roster V003). This changes art paths only.
   Vàng, Na and game behavior keep their original P0A.5-04 definitions. */
(() => {
  const base = new URL("roster-v003/",document.currentScript.src);
  const pack = Object.freeze([
    "co-vang-v2","golden-retriever-v1","pembroke-corgi-v1",
    "siberian-husky-v2","border-collie-v2","beagle-v2"
  ]);
  const battle = Object.freeze({
    beagle:"beagle-v2",
    cardigan:"cardigan-v2",
    collie:"border-collie-v2",
    golden:"golden-retriever-v1",
    husky:"siberian-husky-v2",
    pembroke:"pembroke-corgi-v1"
  });
  const src = id => id ? new URL(id+".webp",base).href : null;
  window.OverDogsArtSet=Object.freeze({
    miloIdle:null,
    yardPortrait:(type,slot) => src(type==="milo"?"milo-v2":type==="pack"?pack[slot]:type==="dachshund"?"dachshund-v2":type==="pug"?"pug-v2":null),
    battlePortrait:id => src(Object.hasOwn(battle,id)?battle[id]:null)
  });
})();
