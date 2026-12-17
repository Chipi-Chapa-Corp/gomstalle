const find = selector => document.querySelector(selector);
const models = find("#models");
const steps = find("#steps");
const compare = find("#compare");
const nav = find("nav");
const strip = find("footer");
const stage = find("#stage");
const dialog = find("dialog");
const angles = [
  "front", "right", "back", "left", "front-right", "back-right",
  "back-left", "front-left", "top", "bottom", "high", "low",
].map(name => name + ".webp");
const catalog = await fetch("/catalog.json").then(response => response.json());
let views = [];
let current;

function label(name) {
  const title = name.replace(/[-_]/g, " ").replaceAll("/", " / ");
  return title.charAt(0).toUpperCase() + title.slice(1);
}

function imageUrl(step, view) {
  return "/images/" + [models.value, step.name, ...view.split("/")].map(encodeURIComponent).join("/");
}

function showModel() {
  const history = catalog[models.value];
  const captures = history.filter(step => step.name !== "references").reverse();
  const references = history.filter(step => step.name === "references");
  find("#count").textContent = "Iterations · " + captures.length;
  steps.replaceChildren();
  nav.replaceChildren();
  compare.replaceChildren(new Option("Compare with…", ""));
  for (const step of [...captures, ...references]) {
    const title = label(step.name);
    steps.add(new Option(title, step.name));
    if (step.name !== "references" && step.images.length) compare.add(new Option(title, step.name));
    const button = document.createElement("button");
    const number = document.createElement("span");
    number.textContent = step.name.match(/^\d+/)?.[0] ?? "◇";
    button.append(number, label(step.name.replace(/^\d+[-_]/, "")));
    button.onclick = () => {
      steps.value = step.name;
      showStep();
    };
    nav.append(button);
  }
  nav.scrollTop = 0;
  current = "front.webp";
  showStep();
}

function selected(select) {
  return catalog[models.value].find(step => step.name === select.value);
}

function showStep() {
  const step = selected(steps);
  find("h1").textContent = label(step.name.replace(/^\d+[-_]/, ""));
  find("#notes").disabled = !step.notes;
  find("h2").textContent = label(step.name);
  find("article").textContent = step.notes;
  for (const button of nav.children) {
    button.ariaCurrent = String(button === nav.children[steps.selectedIndex]);
  }
  compare.disabled = step.name === "references" || compare.length < 3 || !step.images.length;
  if (compare.disabled || compare.value === step.name) compare.value = "";
  for (const option of compare.options) option.disabled = option.value === step.name;
  views = [...new Set([...angles, "overview.png", ...step.images])].filter(view => step.images.includes(view));
  strip.replaceChildren();
  for (const view of views) {
    const button = document.createElement("button");
    const tile = document.createElement("span");
    const index = angles.indexOf(view);
    const sprite = index >= 0 && step.images.includes("overview.png");
    tile.style.backgroundImage = 'url("' + imageUrl(step, sprite ? "overview.png" : view) + '")';
    if (sprite) {
      tile.style.backgroundSize = "400% 300%";
      tile.style.backgroundPosition = (index % 4) * 100 / 3 + "% " + Math.floor(index / 4) * 50 + "%";
    }
    button.title = label(view.replace(/\.[^.]+$/, ""));
    button.setAttribute("aria-label", button.title);
    button.onclick = () => showView(view);
    button.append(tile);
    strip.append(button);
  }
  showView(views.includes(current) ? current : views[0]);
}

function showView(view) {
  current = view;
  stage.replaceChildren();
  find("#previous").hidden = find("#next").hidden = views.length < 2;
  const caption = find("#caption");
  caption.textContent = "";
  if (!view) {
    stage.append(Object.assign(document.createElement("p"), {textContent: "No captures yet"}));
    return;
  }
  const active = strip.children[views.indexOf(view)];
  for (const button of strip.children) button.ariaCurrent = String(button === active);
  active.scrollIntoView({block: "nearest"});
  caption.textContent = active.title;
  const step = selected(steps);
  for (const item of compare.value ? [selected(compare), step] : [step]) {
    const available = item.images.includes(view);
    const pane = document.createElement(available ? "a" : "div");
    if (available) {
      const image = new Image();
      image.alt = label(item.name) + " · " + active.title;
      pane.title = "Open full resolution";
      pane.target = "_blank";
      pane.href = image.src = imageUrl(item, view);
      pane.append(image);
    } else {
      pane.textContent = "View unavailable";
    }
    if (compare.value) {
      const title = document.createElement("small");
      title.textContent = label(item.name);
      pane.append(title);
    }
    stage.append(pane);
  }
}

function advance(delta) {
  if (views.length) showView(views[(views.indexOf(current) + delta + views.length) % views.length]);
}

models.onchange = showModel;
steps.onchange = showStep;
compare.onchange = () => showView(current);
find("#notes").onclick = () => dialog.showModal();
find("#previous").onclick = () => advance(-1);
find("#next").onclick = () => advance(1);
document.onkeydown = event => {
  if (dialog.open || event.target instanceof HTMLSelectElement || event.altKey) return;
  if (event.key === "ArrowLeft") advance(-1);
  if (event.key === "ArrowRight") advance(1);
};
for (const name of Object.keys(catalog)) models.add(new Option(label(name), name));
if (models.length) {
  showModel();
} else {
  find("h1").textContent = "";
  compare.disabled = true;
  showView();
}
