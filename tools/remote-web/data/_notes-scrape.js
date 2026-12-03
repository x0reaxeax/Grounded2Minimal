(async () => {
  const ids = ["AbysmalTrainingNote","AllianceUnlikelyNote","ArchiveNote","BiologyNote","BlackAnthill1Note","BlackAnthill2Note","BlackAnthillVNote","CPFPivotNote","EvacChecklistNote","FailedRescueNote","FinallyMadeItNote","FissureReportNote","ForgottenReportNote","HAMSReduxNote","IndependenceNote","InvitationNote","KeyLimeNote","LadybugLoreNote","LizardLoreNote","MessageSheetNote","OgreTestNote","PapaToeBiterNote","PlanterMemoNote","PumpkinPivotNote","RedactionListNote","RequisitionFormNote","RobotGuidelinesNote","ScribbledWarningNote","SnackbarAnthillNote","SoggyJournalNote","SourInsectsNote","SourPoolNote","SourResearchNote","SourStorageNote","StatueCheckpointNote","SteamedScienceNote","TermiteDayOneNote","TermiteDaySevenNote","TermiteDayThreeNote","UnsentMessageNote","WarTornReport1Note","WarTornReport2Note","WatchOutNote","WoollyAphidsNote","WorkAssignmentsNote","WornPamphletNote","ZiplineTestNote"];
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
        const bad = !res.ok || /not found|404/i.test(name) || /Grounded 2 (Key Items )?Database/i.test(name) || /Notes Database/i.test(name);
        out[idx] = {id, name: bad ? '' : name, icon: bad && !/ICO_/.test(icon) ? '' : (bad ? '' : icon), ok: !bad, status: res.status};
      } catch (e) {
        out[idx] = {id, name:'', icon:'', ok:false, err:String(e)};
      }
    }
  }
  await Promise.all(Array.from({length: conc}, () => worker()));
  return JSON.stringify(out);
})()
