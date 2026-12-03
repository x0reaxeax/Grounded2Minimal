(async () => {
  const ids = ["RecipeFistsNorthern","RecipePonicPatch","RecipeSpicyKatana","RecipeStatueAphid","RecipeStatueCockroachQueen","RecipeStatueKoi","RecipeStatueLizard","RecipeStatueWeevil","RecipeTerrarium"];
  const out = [];
  let i = 0;
  async function worker() {
    while (i < ids.length) {
      const idx = i++;
      const id = ids[idx];
      try {
        const res = await fetch('https://metaforge.app/grounded-2/database/key-item/' + id);
        const html = await res.text();
        const h1 = (html.match(/<h1[^>]*>([^<]+)<\/h1>/i) || [])[1] || '';
        const title = (html.match(/<title>([^|<]+)/i) || [])[1] || '';
        const icon = (html.match(/static\.metaforge\.app\/grounded2\/icons\/items\/([^\"\?]+\.png)/i) || [])[1] || '';
        let name = (h1 || title).replace(/\s+-\s+Key Items.*$/i,'').trim();
        const bad = !res.ok || /Grounded 2 (Key Items )?Database/i.test(name) || /not found|404/i.test(name);
        // try crafting-material fallback
        if (bad) {
          const res2 = await fetch('https://metaforge.app/grounded-2/database/crafting-material/' + id);
          const html2 = await res2.text();
          const h12 = (html2.match(/<h1[^>]*>([^<]+)<\/h1>/i) || [])[1] || '';
          const icon2 = (html2.match(/static\.metaforge\.app\/grounded2\/icons\/items\/([^\"\?]+\.png)/i) || [])[1] || '';
          const name2 = (h12 || '').trim();
          const bad2 = !res2.ok || /Grounded 2 .*Database/i.test(name2);
          out[idx] = {id, name: bad2?'':name2, icon: bad2?'':icon2, ok:!bad2, status:res2.status, via: 'crafting-material'};
        } else {
          out[idx] = {id, name, icon, ok:true, status:res.status, via:'key-item'};
        }
      } catch (e) {
        out[idx] = {id, name:'', icon:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all([worker(), worker(), worker()]);
  return JSON.stringify(out);
})()
