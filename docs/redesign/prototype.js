const get = id => document.getElementById(id);
const preview = get('preview');
const flight = get('flight-scene');
const pause = get('pause-panel');

const notes = {
  home: ['Главная', 'Название и рекорд читаются на спокойном небе. Курьер остаётся центром сцены, переходы доступны большим пальцем.'],
  map: ['Карта районов', 'Выберите открытку, чтобы увидеть условие контракта и награду. Макет включает все семь районов.'],
  flight: ['Полёт', 'Нажмите на письмо, затем выберите ящик или портал. Так в макете можно пройти оба варианта доставки.'],
  result: ['Итоги', 'После доставки сразу видны её маршрут, итог полёта и награда за выполненный контракт.'],
  closet: ['Облики', 'Листайте стрелками или свайпом по портрету. В образце есть стартовый, наградной и покупаемый облики.'],
  settings: ['Настройки', 'Тема действует во всех меню. Чтобы сравнить качество и киносвет, измените их здесь и откройте «Полёт».'],
  help: ['Как играть', 'Три действия объясняются отдельно. В игре к ним добавятся короткие упражнения.'],
  privacy: ['Конфиденциальность', 'Игрок может открыть описание хранения прогресса и использования акселерометра из настроек.']
};

const districts = [
  ['city', 'Бумажный город', 'Город'], ['beach', 'Приливный пляж', 'Пляж'], ['greenhouse', 'Лунная оранжерея', 'Оранжерея'],
  ['copper', 'Медный закат', 'Закат'], ['frost', 'Северные льдины', 'Льдины'], ['observatory', 'Звёздная станция', 'Станция'],
  ['grove', 'Сад фонарей', 'Сад']
];
const contracts = [
  ['Экспресс', 'Доставьте письмо за 12 секунд.', 'Приливный пляж и облик «Бриз»'],
  ['Между мирами', 'Перенесите письмо через портал и доставьте его.', 'Лунная оранжерея и облик «Росинка»'],
  ['Почтовая эстафета', 'Доставьте два письма подряд в одном полёте.', 'Медный закат и облик «Латунный вестник»'],
  ['Чистый маршрут', 'Победите четырёх врагов.', 'Северные льдины и облик «Северный курьер»'],
  ['Выше сияния', 'Поднимитесь на 1 500 единиц над стартом.', 'Звёздная станция и облик «Звездочёт»'],
  ['Орбитальная коллекция', 'Соберите три звёздных оберега за полёт.', 'Сад фонарей и облик «Фонарщик»']
];

const skins = [
  ['courier', 'Курьер', 'Стартовый облик'],
  ['breeze', 'Бриз', 'Награда за контракт «Экспресс»'],
  ['dusk', 'Медный шарф', 'Стоимость в макете — 18 марок']
];
const owned = new Set(['courier']);
let districtIndex = 0;
let skinIndex = 0;
let equipped = 'courier';
let marks = 18;
let screen = 'home';
let activeContract = false;
let returnFocus;
let pointerStart;

const worldPicker = preview.querySelector('.world-picker');
districts.forEach(([, name, label], index) => {
  const button = document.createElement('button');
  button.type = 'button';
  button.dataset.worldIndex = index;
  button.textContent = label;
  button.setAttribute('aria-label', name);
  worldPicker.append(button);
});

function show(key, focus = true) {
  screen = key;
  setPaused(false);
  for (const panel of preview.querySelectorAll('[data-screen]')) panel.hidden = panel.dataset.screen !== key;
  for (const button of document.querySelectorAll('.screen-nav button')) {
    if (button.dataset.nav === key) button.setAttribute('aria-current', 'page');
    else button.removeAttribute('aria-current');
  }
  const [title, copy] = notes[key];
  get('note-title').textContent = title;
  get('note-copy').textContent = copy;
  if (key === 'map') renderMap();
  if (key === 'closet') renderSkin();
  if (focus) {
    const heading = preview.querySelector(`[data-screen="${key}"] h2`);
    heading.tabIndex = -1;
    heading.focus({ preventScroll: true });
  }
}

function renderMap() {
  const open = districtIndex === 0 || (districtIndex === 1 && owned.has('breeze'));
  const [id, name] = districts[districtIndex];
  const [contract, description, reward] = contracts[open ? districtIndex : districtIndex - 1];
  preview.querySelector('.postcard').dataset.world = id;
  get('world-name').textContent = name;
  get('world-status').textContent = open ? 'Открыт' : 'Закрыт';
  get('contract-name').textContent = open ? contract : `Для открытия · ${contract}`;
  get('contract-copy').textContent = description;
  get('contract-reward').textContent = reward;
  const action = preview.querySelector('[data-act="contract"]');
  action.textContent = districtIndex === 0 ? 'Принять контракт' : 'К доступному контракту';
  for (const button of worldPicker.children) button.setAttribute('aria-pressed', Number(button.dataset.worldIndex) === districtIndex);
}

function toggleTheme() {
  const dark = preview.dataset.theme === 'light';
  preview.dataset.theme = dark ? 'dark' : 'light';
  const icon = preview.querySelector('.switch-theme');
  icon.setAttribute('aria-label', dark ? 'Включить светлую тему' : 'Включить тёмную тему');
  icon.querySelector('use').setAttribute('href', dark ? '#i-sun' : '#i-moon');
  get('theme-text').textContent = dark ? 'Тёмное' : 'Светлое';
}

function startFlight(isContract) {
  activeContract = isContract;
  setStep('pickup');
  show('flight');
}

function setStep(step) {
  const targets = {
    pickup: ['Подберите письмо', '680'],
    route: ['Выберите адрес', '940'],
    arrival: ['Найдите ящик на пляже', '1 140']
  };
  const [hint, height] = targets[step];
  flight.dataset.step = step;
  flight.dataset.area = step === 'arrival' ? 'beach' : 'city';
  get('flight-title').textContent = hint;
  get('height').textContent = height;
  flight.querySelector('.pickup-button').hidden = step !== 'pickup';
  flight.querySelector('.local-button').hidden = step === 'pickup';
  flight.querySelector('.local-button span').textContent = step === 'arrival' ? 'Ящик на пляже' : 'Ближний ящик';
  flight.querySelector('.portal-button').hidden = step !== 'route' || activeContract;
  if (step === 'route' || step === 'arrival') flight.querySelector('.local-button').focus({ preventScroll: true });
}

function deliver() {
  const distant = flight.dataset.step === 'arrival';
  const earned = 2;
  marks += earned;
  get('result-stamps').textContent = `+${earned}`;
  get('result-height').textContent = distant ? '1 280' : '1 050';
  get('result-context').textContent = distant ? 'Через портал · Приливный пляж' : 'Ближний адрес · Бумажный город';

  const newReward = activeContract && !owned.has('breeze');
  if (newReward) owned.add('breeze');
  get('result-reward-title').textContent = newReward ? 'Награда получена' : 'Следующая цель';
  get('result-reward-copy').textContent = newReward ? 'Приливный пляж и облик «Бриз» открыты.' : 'Откройте карту, чтобы выбрать следующий контракт.';
  show('result');
}

function setPaused(value) {
  if (value) returnFocus = document.activeElement;
  pause.hidden = !value;
  flight.inert = value;
  if (value) pause.querySelector('[data-act="resume"]').focus();
}

function renderSkin() {
  const [id, name, source] = skins[skinIndex];
  get('skin-portrait').dataset.skin = id;
  const markForm = { one: 'марка', few: 'марки', many: 'марок' }[markPlural.select(marks)];
  get('wallet').textContent = `${marks} ${markForm}`;
  get('skin-index').textContent = `${skinIndex + 1} / ${skins.length}`;
  get('skin-name').textContent = name;
  get('skin-source').textContent = source;
  const action = get('skin-action');
  action.disabled = id === equipped || (id === 'dusk' && !owned.has(id) && marks < 18);
  if (id === equipped) action.textContent = 'Надет';
  else if (owned.has(id)) action.textContent = 'Надеть';
  else if (id === 'breeze') action.textContent = 'К испытанию';
  else action.textContent = marks >= 18 ? 'Купить за 18 марок' : 'Нужно 18 марок';
}

function shiftSkin(offset) {
  skinIndex = (skinIndex + offset + skins.length) % skins.length;
  renderSkin();
}

function selectSkin() {
  const [id] = skins[skinIndex];
  if (owned.has(id)) equipped = id;
  else if (id === 'breeze') {
    districtIndex = 0;
    show('map');
  } else if (marks >= 18) {
    marks -= 18;
    owned.add(id);
    equipped = id;
  }
  renderSkin();
}

const actions = {
  theme: toggleTheme,
  fly: () => startFlight(false),
  contract: () => {
    if (districtIndex === 0) startFlight(true);
    else {
      districtIndex = 0;
      renderMap();
      worldPicker.firstElementChild.focus();
    }
  },
  pickup: () => setStep('route'),
  portal: () => setStep('arrival'),
  deliver,
  pause: () => setPaused(true),
  resume: () => { setPaused(false); returnFocus?.focus(); },
  'prev-skin': () => shiftSkin(-1),
  'next-skin': () => shiftSkin(1),
  skin: selectSkin
};

document.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  if (button.dataset.worldIndex !== undefined) {
    districtIndex = Number(button.dataset.worldIndex);
    renderMap();
  } else if (button.dataset.nav === 'flight') startFlight(false);
  else if (button.dataset.nav) show(button.dataset.nav);
  else if (button.dataset.act) actions[button.dataset.act]();
});

document.addEventListener('keydown', event => {
  if (screen === 'flight' && event.key === 'Escape') {
    if (pause.hidden) setPaused(true);
    else actions.resume();
  }
});

const portrait = get('skin-portrait');
portrait.addEventListener('pointerdown', event => {
  pointerStart = event.clientX;
  portrait.setPointerCapture(event.pointerId);
});
portrait.addEventListener('pointerup', event => {
  if (pointerStart === undefined) return;
  const distance = event.clientX - pointerStart;
  if (Math.abs(distance) >= 38) shiftSkin(distance < 0 ? 1 : -1);
  pointerStart = undefined;
});
portrait.addEventListener('pointercancel', () => { pointerStart = undefined; });

get('quality').addEventListener('change', event => { preview.dataset.quality = event.target.value; });
get('lighting').addEventListener('change', event => { preview.dataset.lighting = event.target.checked; });
get('reduced').addEventListener('change', event => { preview.dataset.reduced = event.target.checked; });
const markPlural = new Intl.PluralRules('ru');
show('home', false);
