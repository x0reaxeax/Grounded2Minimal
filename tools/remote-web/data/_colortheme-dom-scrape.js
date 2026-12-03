(async () => {
  const ids = ["ColorThemeAquatic","ColorThemeBurgl","ColorThemeClassicOminent","ColorThemeDarkMode","ColorThemeDefaultHoops","ColorThemeDefaultMax","ColorThemeDefaultPete","ColorThemeDefaultWillow","ColorThemeLCD","ColorThemeRangerStation","ColorThemeRetroMaine","ColorThemeSubjectV"];
  const out = [];
  for (const id of ids) {
    const url = 'https://grounded2.th.gl/db/key-items/key_items_' + id;
    // navigate via fetch + DOMParser equivalent in page
    const res = await fetch(url);
    const html = await res.text();
    const doc = new DOMParser().parseFromString(html, 'text/html');
    const h1 = (doc.querySelector('h1')?.textContent || '').trim();
    // hero sprite near h1
    let objectPosition = '';
    const imgs = [...doc.querySelectorAll('img')];
    // static HTML may not have computed styles; look for inline style object-position
    const styled = [...doc.querySelectorAll('[style*="object-position"], img[style*="object"]')];
    // Also search raw HTML for object-position near ColorTheme / first icon container
    const posM = html.match(/object-position:\s*([-0-9.]+px)\s+([-0-9.]+px)/i);
    if (posM) objectPosition = posM[1] + ' ' + posM[2];
    // title fallback
    const title = (doc.querySelector('title')?.textContent || '').split('–')[0].split('|')[0].trim();
    const name = h1 || title;
    out.push({ id, name, title, objectPosition, status: res.status, ok: !!name });
  }
  return JSON.stringify(out);
})()
