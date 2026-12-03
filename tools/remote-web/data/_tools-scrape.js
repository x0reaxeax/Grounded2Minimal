(async () => {
  const ids = ["Omnitool","Omnitool_Ally","Omnitool_Max","Omnitool_Pete","Omnitool_Willow","OmniToolChopping_Tier0","OmniToolChopping_Tier1","OmniToolChopping_Tier2","OmniToolChopping_Tier3","OmniToolChopping_Tier4","OmniToolChopping_Tier5","OmniToolDigging_Tier0","OmniToolDigging_Tier1","OmniToolDigging_Tier2","OmniToolDigging_Tier3","OmniToolDigging_Tier4","OmniToolMining_Tier0","OmniToolMining_Tier1","OmniToolMining_Tier2","OmniToolMining_Tier3","OmniToolMining_Tier4","OmniToolMining_Tier5","OmniToolRepairing_Tier0","OmniToolRepairing_Tier1","OmniToolRepairing_Tier2","OmniToolRepairing_Tier3","OmniToolUnderwaterHarvesting_Tier0","OmniToolUnderwaterHarvesting_Tier1","OmniToolUnderwaterHarvesting_Tier2","OmniToolUnderwaterHarvesting_Tier3"];
  const out = [];
  const conc = 6;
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
        const bad = !res.ok || /not found|404/i.test(name) || /Grounded 2 Database/i.test(name);
        out[idx] = {id, name: bad ? '' : name, icon: bad ? '' : icon, ok: !bad, status: res.status};
      } catch (e) {
        out[idx] = {id, name:'', icon:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all(Array.from({length: conc}, () => worker()));
  return JSON.stringify(out);
})()