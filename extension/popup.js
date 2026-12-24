const { blocked, error } = await chrome.runtime.sendMessage({});
document.body.classList.toggle('off', blocked === true);
document.getElementById('state').textContent = error ? 'Something went wrong' : blocked ? 'Work is off' : 'Work is on';
document.getElementById('note').textContent = error
  ?? (blocked ? 'Pages in this profile are blocked.' : 'Pages in this profile load as usual.')
  + ' Switch it in the Work Block app.';
