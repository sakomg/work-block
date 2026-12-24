// `work off` and `work on` write state.json next to this file.
// An unpacked extension reads it from disk, so no network or native helper is needed.
const RULE_ID = 1;
const RULE = {
  id: RULE_ID,
  priority: 1,
  action: { type: 'block' },
  condition: { resourceTypes: Object.values(chrome.declarativeNetRequest.ResourceType) },
};

async function isBlocked() {
  return (await chrome.declarativeNetRequest.getDynamicRules()).length > 0;
}

async function setBlocked(blocked) {
  if (blocked !== (await isBlocked())) {
    await chrome.declarativeNetRequest.updateDynamicRules({
      removeRuleIds: [RULE_ID],
      addRules: blocked ? [RULE] : [],
    });
    // Reloading drops open connections when blocking and restores pages when unblocking.
    for (const tab of await chrome.tabs.query({})) {
      chrome.tabs.reload(tab.id).catch(() => {});
    }
  }
  await chrome.action.setBadgeText({ text: blocked ? 'OFF' : '' });
}

async function readCommand() {
  try {
    const response = await fetch(chrome.runtime.getURL('state.json'), { cache: 'no-store' });
    const command = await response.json();
    if (typeof command.blocked === 'boolean') return command;
  } catch {
    // Missing or half-written file: keep the current mode.
  }
  return null;
}

async function sync() {
  const command = await readCommand();
  await setBlocked(command ? command.blocked : await isBlocked());
}

let queue = Promise.resolve();
function enqueue(task) {
  const result = queue.then(task);
  queue = result.catch(() => {});
  return result;
}

chrome.alarms.create('sync', { periodInMinutes: 0.5 });
chrome.alarms.onAlarm.addListener(() => enqueue(sync));
chrome.runtime.onStartup.addListener(() => enqueue(sync));
chrome.runtime.onInstalled.addListener(() => enqueue(sync));
enqueue(sync);

// The popup asks for the state. It never changes it.
chrome.runtime.onMessage.addListener((message, sender, reply) => {
  enqueue(async () => {
    await sync();
    return { blocked: await isBlocked() };
  }).then(reply, (error) => reply({ error: error.message }));
  return true;
});
