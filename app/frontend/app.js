// --- Instance info box ---

const infoBox = document.getElementById("info");
const podEl = document.getElementById("pod");
const versionEl = document.getElementById("version");

// Stable color per pod name.
function podColor(name) {
  let hash = 0;
  for (const ch of name) {
    hash = (hash * 31 + ch.charCodeAt(0)) >>> 0;
  }
  return `hsl(${hash % 360}, 70%, 85%)`;
}

async function refreshInfo() {
  try {
    const res = await fetch("/api/info", { cache: "no-store" });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    podEl.textContent = data.pod;
    versionEl.textContent = data.version;
    document.body.style.backgroundColor = podColor(data.pod);
    infoBox.classList.remove("error");
  } catch (err) {
    podEl.textContent = "brak odpowiedzi";
    versionEl.textContent = err.message;
    infoBox.classList.add("error");
  }
}

// --- Todos ---

const list = document.getElementById("todos");
const form = document.getElementById("add-form");
const titleInput = document.getElementById("title");

const todoError = document.getElementById("todo-error");

// fetch() rejects only on network errors, so check the HTTP status too.
async function request(url, options) {
  const res = await fetch(url, options);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res;
}

// Runs an action, then shows its error or clears the previous one.
async function run(action) {
  try {
    await action();
    todoError.textContent = "";
  } catch (err) {
    todoError.textContent = `Operacja nie powiodła się: ${err.message}`;
  }
}

async function loadTodos() {
  const res = await request("/api/todos");
  const todos = await res.json();
  list.replaceChildren();
  for (const todo of todos) {
    const li = document.createElement("li");
    const span = document.createElement("span");
    span.textContent = todo.title;
    const btn = document.createElement("button");
    btn.textContent = "Usuń";
    btn.onclick = () => run(async () => {
      await request(`/api/todos/${todo.id}`, { method: "DELETE" });
      await loadTodos();
    });
    li.append(span, btn);
    list.append(li);
  }
}

form.onsubmit = (event) => {
  event.preventDefault();
  run(async () => {
    await request("/api/todos", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: titleInput.value }),
    });
    titleInput.value = "";
    await loadTodos();
  });
};

// --- Init ---

refreshInfo();
setInterval(refreshInfo, 2000);
run(loadTodos);
