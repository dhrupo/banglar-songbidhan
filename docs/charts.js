const SVG_NS = 'http://www.w3.org/2000/svg';
const BANGLA_DIGITS = '০১২৩৪৫৬৭৮৯';
const BANGLA_SUFFIX = { A: 'ক', B: 'খ', C: 'গ', D: 'ঘ', E: 'ঙ' };

const numberFormats = new Map();
export const bnNumber = (value, digits = 0) => {
  if (!numberFormats.has(digits)) {
    numberFormats.set(digits, new Intl.NumberFormat('bn-BD', { minimumFractionDigits: digits, maximumFractionDigits: digits }));
  }
  return numberFormats.get(digits).format(value);
};
export const percent = share => `${bnNumber(share * 100)}%`;
export const bnYear = year => String(year).replace(/\d/g, d => BANGLA_DIGITS[d]);
export const bnArticle = number => bnYear(number).replace(/[A-E]/g, letter => BANGLA_SUFFIX[letter]);

export function el(tag, props = {}, ...children) {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children.filter(child => child !== null && child !== undefined));
  return node;
}

function svg(tag, attrs = {}, ...children) {
  const node = document.createElementNS(SVG_NS, tag);
  for (const [name, value] of Object.entries(attrs)) node.setAttribute(name, value);
  node.append(...children);
  return node;
}

const scale = (d0, d1, r0, r1) => value => r0 + (value - d0) / (d1 - d0) * (r1 - r0);

const tooltip = document.getElementById('tooltip');

function showTooltip(target, lines) {
  tooltip.replaceChildren(...lines.map((line, i) => el('div', { className: i === 0 ? 'tip-value' : 'tip-line' }, line)));
  tooltip.hidden = false;
  const box = target.getBoundingClientRect();
  const width = tooltip.offsetWidth;
  const left = Math.min(Math.max(8, box.left + box.width / 2 - width / 2), window.innerWidth - width - 8);
  const above = box.top - tooltip.offsetHeight - 10;
  tooltip.style.left = `${left + window.scrollX}px`;
  tooltip.style.top = `${(above > 8 ? above : box.bottom + 10) + window.scrollY}px`;
}

export function hideTooltip() {
  tooltip.hidden = true;
}

document.addEventListener('keydown', event => { if (event.key === 'Escape') hideTooltip(); });

function bindMark(mark, { label, lines, onSelect }) {
  mark.setAttribute('aria-label', label);
  mark.setAttribute('role', onSelect ? 'button' : 'img');
  mark.classList.add('mark');
  const show = () => showTooltip(mark, lines);
  mark.addEventListener('pointerenter', show);
  mark.addEventListener('pointerleave', hideTooltip);
  mark.addEventListener('focus', show);
  mark.addEventListener('blur', hideTooltip);
  if (!onSelect) return;
  mark.addEventListener('click', onSelect);
  mark.addEventListener('keydown', event => {
    if (event.key !== 'Enter' && event.key !== ' ') return;
    event.preventDefault();
    onSelect();
  });
}

const ARROW_STEPS = { ArrowRight: [1, 0], ArrowLeft: [-1, 0], ArrowDown: [0, 1], ArrowUp: [0, -1] };

// One Tab stop per chart; arrow keys move between its marks (columns = marks per row).
function enableArrowKeyNavigation(marks, columns = marks.length) {
  marks.forEach((mark, i) => mark.setAttribute('tabindex', i === 0 ? '0' : '-1'));
  marks.forEach((mark, i) => mark.addEventListener('keydown', event => {
    const step = ARROW_STEPS[event.key];
    if (!step) return;
    event.preventDefault();
    const next = marks[i + step[0] + step[1] * columns];
    if (!next) return;
    mark.setAttribute('tabindex', '-1');
    next.setAttribute('tabindex', '0');
    next.focus();
  }));
}

function frame(container, height, summary, minWidth = 280) {
  const width = Math.max(minWidth, container.clientWidth);
  const root = svg('svg', { width, height, viewBox: `0 0 ${width} ${height}`, role: 'group', 'aria-label': summary });
  container.replaceChildren(root);
  return { root, width, height };
}

function gridY(root, ticks, y, x0, x1, format = bnNumber) {
  for (const tick of ticks) {
    root.append(svg('line', { class: 'grid', x1: x0, x2: x1, y1: y(tick), y2: y(tick) }));
    root.append(svg('text', { class: 'tick', x: x0 - 6, y: y(tick) + 4, 'text-anchor': 'end' }, format(tick)));
  }
}

function axisX(root, ticks, x, y0, lineEnd = ticks[ticks.length - 1]) {
  root.append(svg('line', { class: 'axis', x1: x(ticks[0]), x2: x(lineEnd), y1: y0, y2: y0 }));
  for (const tick of ticks) root.append(svg('text', { class: 'tick', x: x(tick), y: y0 + 18, 'text-anchor': 'middle' }, bnYear(tick)));
}

function stepPath(years, x, y, fromYear, toYear) {
  let path = `M${x(fromYear)},${y(0)}`;
  years.forEach((year, i) => { path += ` H${x(year)} V${y(i + 1)}`; });
  return `${path} H${x(toYear)}`;
}

export function yearFraction(isoDate) {
  const [year, month, day] = isoDate.split('-').map(Number);
  return year + (Date.UTC(year, month - 1, day) - Date.UTC(year, 0, 1)) / (365.25 * 86400000);
}

function drawEraBands(root, eras, { x, top, bottom, lastYear }) {
  eras.forEach((era, i) => {
    const x0 = x(yearFraction(era.start));
    const x1 = x(era.end ? yearFraction(era.end) : lastYear);
    const band = svg('g', { class: `era ${i % 2 ? 'era-even' : 'era-odd'}` },
      svg('rect', { x: x0, y: top, width: x1 - x0, height: bottom - top }));
    root.append(band);
    const label = svg('text', { class: 'era-label', x: (x0 + x1) / 2, y: top - 8, 'text-anchor': 'middle' }, era.short);
    band.append(label);
    if (label.getComputedTextLength() + 6 > x1 - x0) label.remove();
  });
}

export function drawTimeline(container, amendments, { firstYear, lastYear, eras, passedOn, describe, onSelect }) {
  const { root, width, height } = frame(container, 300, `${bnNumber(amendments.length)}টি সংশোধনের সময়রেখা`);
  const margin = { left: 36, right: 18, top: 34, bottom: 34 };
  const endOfLastYear = lastYear + 1;
  const x = scale(firstYear, endOfLastYear, margin.left, width - margin.right);
  const y = scale(0, 20, height - margin.bottom, margin.top);
  drawEraBands(root, eras, { x, top: margin.top, bottom: y(0), lastYear: endOfLastYear });
  gridY(root, [0, 5, 10, 15, 20], y, margin.left, width - margin.right);
  axisX(root, [firstYear, 1980, 1990, 2000, 2010, lastYear], x, y(0), endOfLastYear);
  const years = amendments.map(passedOn);
  root.append(svg('path', { class: 'line ink', d: stepPath(years, x, y, firstYear, endOfLastYear) }));
  const centers = years.map((year, i) => [x(year), y(i + 1)]);
  // Same-day amendments sit one step apart; a full-size hit circle would swallow the neighbour's dot.
  const hitRadius = ([cx, cy]) => Math.min(12, ...centers.filter(([ox, oy]) => ox !== cx || oy !== cy)
    .map(([ox, oy]) => Math.hypot(ox - cx, oy - cy) / 2));
  const marks = amendments.map((amendment, i) => {
    const [cx, cy] = centers[i];
    const shape = amendment.court.status === 'restored'
      ? svg('rect', { class: 'dot', x: cx - 5, y: cy - 5, width: 10, height: 10, transform: `rotate(45 ${cx} ${cy})` })
      : svg('circle', { class: 'dot', cx, cy, r: 5 });
    const mark = svg('g', { 'data-amendment': amendment.ordinal, 'data-status': amendment.court.status, class: `status-${amendment.court.status}` },
      svg('circle', { class: 'hit', cx, cy, r: hitRadius(centers[i]) }), shape);
    const { label, lines } = describe(amendment);
    bindMark(mark, { label, lines, onSelect: () => onSelect(amendment) });
    root.append(mark);
    return mark;
  });
  const last = amendments[amendments.length - 1];
  root.append(svg('text', { class: 'direct-label', x: x(years[years.length - 1]) + 10, y: y(amendments.length) - 8 },
    `${bnNumber(amendments.length)}টি, ${bnYear(last.year)} পর্যন্ত`));
  enableArrowKeyNavigation(marks);
}

export function drawDecades(container, entries, { describe }) {
  const { root, width, height } = frame(container, 220, 'দশক অনুযায়ী সংশোধনের সংখ্যা');
  const margin = { left: 30, right: 8, top: 22, bottom: 30 };
  const band = (width - margin.left - margin.right) / entries.length;
  const y = scale(0, 6, height - margin.bottom, margin.top);
  gridY(root, [0, 2, 4, 6], y, margin.left, width - margin.right);
  const marks = entries.map(([decade, count], i) => {
    const center = margin.left + band * i + band / 2;
    const barWidth = Math.min(24, band * 0.6);
    const top = y(count);
    const bar = count > 0
      ? svg('path', { class: 'bar', d: roundedTopBar(center - barWidth / 2, top, barWidth, y(0) - top) })
      : svg('g');
    const mark = svg('g', { 'data-decade': decade },
      svg('rect', { class: 'hit', x: center - band / 2, y: margin.top, width: band, height: y(0) - margin.top }),
      bar,
      svg('text', { class: 'value', x: center, y: top - 6, 'text-anchor': 'middle' }, bnNumber(count)),
      svg('text', { class: 'tick', x: center, y: y(0) + 18, 'text-anchor': 'middle' }, bnYear(decade)));
    bindMark(mark, describe(decade, count));
    root.append(mark);
    return mark;
  });
  enableArrowKeyNavigation(marks);
}

function roundedTopBar(x, y, width, height) {
  const r = Math.min(4, height, width / 2);
  return `M${x},${y + height} V${y + r} Q${x},${y} ${x + r},${y} H${x + width - r} Q${x + width},${y} ${x + width},${y + r} V${y + height} Z`;
}

const heatLevel = count => count === 0 ? 0 : count === 1 ? 1 : count <= 3 ? 2 : count <= 9 ? 3 : 4;

const HEAT_ROW = { height: 30, gap: 4 };
const HEAT_MIN_COLUMN = 48;

function drawPartHeads(root, parts, { labelWidth, cellWidth }) {
  const group = svg('g');
  root.append(group);
  const heads = parts.map((part, j) => {
    const head = svg('text', { class: 'tick part-head', x: labelWidth + cellWidth * j + cellWidth / 2, y: 0, 'text-anchor': 'middle' }, part.short);
    group.append(head);
    return head;
  });
  const rotated = heads.some(head => head.getComputedTextLength() > cellWidth - 4);
  if (rotated) {
    heads.forEach(head => {
      head.setAttribute('text-anchor', 'start');
      head.setAttribute('transform', `rotate(-40 ${head.getAttribute('x')} 0)`);
    });
  }
  const top = rotated ? 84 : 34;
  group.setAttribute('transform', `translate(0 ${top - 10})`);
  return top;
}

export function drawHeatmap(container, amendments, parts, { partOf, rowLabel, describe }) {
  const labelWidth = 116;
  const rowStep = HEAT_ROW.height + HEAT_ROW.gap;
  const minWidth = labelWidth + parts.length * HEAT_MIN_COLUMN;
  const { root, width } = frame(container, 0, 'সংশোধন ও সংবিধানের ভাগ অনুযায়ী বদলানো অনুচ্ছেদ', minWidth);
  const cellWidth = (width - labelWidth) / parts.length;
  const top = drawPartHeads(root, parts, { labelWidth, cellWidth });
  const height = top + amendments.length * rowStep;
  root.setAttribute('height', height);
  root.setAttribute('viewBox', `0 0 ${width} ${height}`);
  const marks = [];
  amendments.forEach((amendment, i) => {
    const rowY = top + i * rowStep;
    root.append(svg('text', { class: 'tick row-label', x: labelWidth - 10, y: rowY + HEAT_ROW.height / 2 + 4, 'text-anchor': 'end' }, rowLabel(amendment)));
    parts.forEach((part, j) => {
      const articles = amendment.touches.filter(number => partOf(number) === part);
      const level = heatLevel(articles.length);
      const cx = labelWidth + cellWidth * j;
      const mark = svg('g', { 'data-amendment': amendment.ordinal, 'data-part': part.id },
        svg('rect', { class: `cell heat-${level}`, x: cx + 2, y: rowY, width: cellWidth - 4, height: HEAT_ROW.height, rx: 4 }));
      if (articles.length) {
        mark.append(svg('text', { class: `cell-count on-heat-${level}`, x: cx + cellWidth / 2, y: rowY + HEAT_ROW.height / 2 + 4, 'text-anchor': 'middle' },
          bnNumber(articles.length)));
      }
      bindMark(mark, describe(amendment, part, articles));
      root.append(mark);
      marks.push(mark);
    });
  });
  enableArrowKeyNavigation(marks, parts.length);
}

export function drawArcs(container, edges, { describe, onSelect }) {
  const nodes = [...new Set(edges.flatMap(edge => [edge.a, edge.b]))].sort(compareArticles);
  const { root, width, height } = frame(container, 260, `${bnNumber(edges.length)}টি অনুচ্ছেদ-জোড়া, যারা একাধিক সংশোধনে একসঙ্গে বদলেছে`);
  const baseline = height - 44;
  const x = scale(0, nodes.length - 1, 24, width - 24);
  const position = new Map(nodes.map((node, i) => [node, x(i)]));
  const widest = Math.max(...edges.map(edge => position.get(edge.b) - position.get(edge.a))) / 2;
  const squash = Math.min(1, (baseline - 12) / widest);
  const marks = edges.map(edge => {
    const xa = position.get(edge.a);
    const xb = position.get(edge.b);
    const rx = (xb - xa) / 2;
    const d = `M${xa},${baseline} A${rx},${rx * squash} 0 0 1 ${xb},${baseline}`;
    const mark = svg('g', { 'data-pair': `${edge.a}-${edge.b}` },
      svg('path', { class: 'hit-line', d }), svg('path', { class: `arc weight-${edge.weight}`, d }));
    bindMark(mark, { ...describe(edge), onSelect: () => onSelect(edge) });
    root.append(mark);
    return mark;
  });
  const tight = (width - 48) / nodes.length < 36;
  for (const node of nodes) {
    const nx = position.get(node);
    root.append(svg('circle', { class: 'node', cx: nx, cy: baseline, r: 4 }));
    root.append(svg('text', {
      class: 'tick', x: nx, y: baseline + 18, 'text-anchor': tight ? 'end' : 'middle',
      transform: tight ? `rotate(-60 ${nx} ${baseline + 18})` : '',
    }, bnArticle(node)));
  }
  enableArrowKeyNavigation(marks);
}

export function compareArticles(a, b) {
  const [, na, sa] = a.match(/^(\d+)(.*)$/) || [, 1e6, a];
  const [, nb, sb] = b.match(/^(\d+)(.*)$/) || [, 1e6, b];
  return Number(na) - Number(nb) || sa.localeCompare(sb);
}

export function drawProjection(container, years, scenarios, { firstYear, nowYear, horizonYear, describeYear }) {
  const { root, width, height } = frame(container, 300, 'সংশোধনের মোট সংখ্যা, আর এই ধারা চললে আগামী দশ বছরের সম্ভাব্য পরিসর');
  const margin = { left: 36, right: 18, top: 24, bottom: 34 };
  const x = scale(firstYear, horizonYear, margin.left, width - margin.right);
  const y = scale(0, 25, height - margin.bottom, margin.top);
  gridY(root, [0, 5, 10, 15, 20, 25], y, margin.left, width - margin.right);
  axisX(root, [firstYear, 1990, 2010, nowYear, horizonYear], x, y(0));
  const count = years.length;
  for (const scenario of scenarios) {
    const at = value => y(count + value);
    root.append(svg('path', {
      class: `band ${scenario.key}`,
      d: `M${x(nowYear)},${at(0)} L${x(horizonYear)},${at(scenario.high)} L${x(horizonYear)},${at(scenario.low)} Z`,
    }));
    root.append(svg('path', { class: `line dashed ${scenario.key}`, d: `M${x(nowYear)},${at(0)} L${x(horizonYear)},${at(scenario.expected)}` }));
  }
  root.append(svg('path', { class: 'line ink', d: stepPath(years, x, y, firstYear, nowYear) }));
  root.append(svg('line', { class: 'reference', x1: x(nowYear), x2: x(nowYear), y1: margin.top, y2: y(0) }));
  const trendLabel = svg('text', { class: 'reference-label', x: x(nowYear) + 6, y: margin.top + 10 }, 'এই ধারা চললে →');
  const todayLabel = svg('text', { class: 'reference-label', x: x(nowYear) - 6, y: margin.top + 10, 'text-anchor': 'end' }, `আজ (${bnYear(nowYear)})`);
  root.append(trendLabel, todayLabel);
  if (x(nowYear) + 6 + trendLabel.getComputedTextLength() > width) {
    trendLabel.setAttribute('x', x(nowYear) - 6);
    trendLabel.setAttribute('text-anchor', 'end');
    todayLabel.setAttribute('y', margin.top + 26);
  }
  const cursor = svg('line', { class: 'crosshair', x1: 0, x2: 0, y1: margin.top, y2: y(0), visibility: 'hidden' });
  const overlay = svg('rect', { class: 'overlay', x: margin.left, y: margin.top, width: width - margin.left - margin.right, height: y(0) - margin.top, tabindex: 0 });
  root.append(cursor, overlay);
  attachYearCursor(overlay, cursor, { x, firstYear, lastYear: horizonYear, startYear: nowYear, describeYear });
}

function attachYearCursor(overlay, cursor, { x, firstYear, lastYear, startYear, describeYear }) {
  let year = startYear;
  overlay.setAttribute('role', 'slider');
  overlay.setAttribute('aria-label', 'বছর বেছে নিন');
  overlay.setAttribute('aria-valuemin', firstYear);
  overlay.setAttribute('aria-valuemax', lastYear);
  const announceYear = () => {
    const lines = describeYear(year);
    overlay.setAttribute('aria-valuenow', year);
    overlay.setAttribute('aria-valuetext', lines.join(', '));
    return lines;
  };
  announceYear();
  const show = () => {
    cursor.setAttribute('x1', x(year));
    cursor.setAttribute('x2', x(year));
    cursor.setAttribute('visibility', 'visible');
    showTooltip(cursor, announceYear());
  };
  const hide = () => { cursor.setAttribute('visibility', 'hidden'); hideTooltip(); };
  overlay.addEventListener('pointermove', event => {
    const box = overlay.getBoundingClientRect();
    const share = (event.clientX - box.left) / box.width;
    year = Math.round(firstYear + share * (lastYear - firstYear));
    show();
  });
  overlay.addEventListener('pointerleave', hide);
  overlay.addEventListener('focus', show);
  overlay.addEventListener('blur', hide);
  overlay.addEventListener('keydown', event => {
    const step = event.key === 'ArrowRight' || event.key === 'ArrowUp' ? 1 : event.key === 'ArrowLeft' || event.key === 'ArrowDown' ? -1 : 0;
    if (!step) return;
    event.preventDefault();
    year = Math.min(lastYear, Math.max(firstYear, year + step));
    show();
  });
}

export const nearestPoint = (points, share) =>
  points.reduce((best, p) => Math.abs(p[0] - share) < Math.abs(best[0] - share) ? p : best);

export function drawLorenz(container, points, { describePoint }) {
  const size = Math.min(container.clientWidth, 360);
  const { root } = frame(container, size, 'লরেঞ্জ রেখা: অনুচ্ছেদের মধ্যে পরিবর্তন কতটা অসমভাবে ছড়ানো');
  const margin = 36;
  const x = scale(0, 1, margin, size - 12);
  const y = scale(0, 1, size - margin + 8, 12);
  gridY(root, [0, 0.5, 1], y, margin, size - 12, percent);
  for (const tick of [0, 0.5, 1]) root.append(svg('text', { class: 'tick', x: x(tick), y: y(0) + 18, 'text-anchor': 'middle' }, percent(tick)));
  const curve = points.map(([px, py]) => `${x(px)},${y(py)}`).join(' L');
  root.append(svg('path', { class: 'wash', d: `M${curve} L${x(1)},${y(0)} L${x(0)},${y(0)} Z` }));
  root.append(svg('line', { class: 'reference', x1: x(0), y1: y(0), x2: x(1), y2: y(1) }));
  root.append(svg('text', { class: 'reference-label', x: x(0.42), y: y(0.5) - 6, transform: `rotate(-45 ${x(0.42)} ${y(0.5) - 6})` }, 'সমান বণ্টন হলে'));
  root.append(svg('path', { class: 'line s1', d: `M${curve}` }));
  const marks = [0.5, 0.8, 0.9].map(share => {
    const point = nearestPoint(points, share);
    const mark = svg('g', {},
      svg('circle', { class: 'hit', cx: x(point[0]), cy: y(point[1]), r: 12 }),
      svg('circle', { class: 'dot s1', cx: x(point[0]), cy: y(point[1]), r: 4.5 }));
    bindMark(mark, describePoint(point));
    root.append(mark);
    return mark;
  });
  enableArrowKeyNavigation(marks);
}
