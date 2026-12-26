/**
 * Enshaal Khata Admin Portal - Frontend Controller
 */

const API_BASE = '/api/v1/admin';

// Application State
const state = {
  token: localStorage.getItem('digikhata_admin_token') || null,
  currentTab: 'analytics',
  adminProfile: null,
  users: {
    page: 1,
    limit: 15,
    search: '',
    roleFilter: '',
    statusFilter: '',
    totalPages: 1,
    total: 0,
  },
  blacklist: {
    page: 1,
    limit: 20,
    search: '',
    totalPages: 1,
    total: 0,
  },
  pendingConfirmAction: null,
  searchDebounceTimer: null,
};

// ============================================================================
// Initialization & Authentication
// ============================================================================

document.addEventListener('DOMContentLoaded', async () => {
  if (state.token) {
    const isValid = await verifyCurrentSession();
    if (isValid) {
      showDashboard();
      return;
    }
  }
  showLogin();
});

async function apiRequest(endpoint, options = {}) {
  const headers = options.headers || {};
  if (state.token) {
    headers['Authorization'] = `Bearer ${state.token}`;
  }
  if (options.body && !(options.body instanceof FormData)) {
    headers['Content-Type'] = 'application/json';
  }

  try {
    const response = await fetch(`${API_BASE}${endpoint}`, {
      ...options,
      headers,
    });

    if (response.status === 401) {
      handleUnauthorized();
      throw new Error('Session expired or unauthorized');
    }

    const data = await response.json();
    if (!response.ok) {
      const errorMsg = data.detail || data.message || 'Operation failed';
      throw new Error(errorMsg);
    }
    return data;
  } catch (err) {
    console.error(`API Error on ${endpoint}:`, err);
    throw err;
  }
}

async function verifyCurrentSession() {
  try {
    const data = await apiRequest('/auth/me');
    state.adminProfile = data;
    document.getElementById('display-admin-username').textContent = data.username || 'admin';
    return true;
  } catch {
    state.token = null;
    localStorage.removeItem('digikhata_admin_token');
    return false;
  }
}

function showLogin() {
  document.getElementById('login-view').classList.remove('hidden');
  document.getElementById('dashboard-view').classList.add('hidden');
}

function showDashboard() {
  document.getElementById('login-view').classList.add('hidden');
  document.getElementById('dashboard-view').classList.remove('hidden');
  switchTab(state.currentTab);
}

async function handleAdminLogin(event) {
  event.preventDefault();
  const usernameInput = document.getElementById('login-username').value.trim();
  const passwordInput = document.getElementById('login-password').value;
  const errorEl = document.getElementById('login-error');
  const btn = document.getElementById('login-btn');

  errorEl.classList.add('hidden');
  btn.disabled = true;

  try {
    const data = await apiRequest('/auth/login', {
      method: 'POST',
      body: JSON.stringify({
        username: usernameInput,
        password: passwordInput,
      }),
    });

    state.token = data.access_token;
    localStorage.setItem('digikhata_admin_token', data.access_token);
    state.adminProfile = { username: data.username, role: data.role };
    document.getElementById('display-admin-username').textContent = data.username;

    showToast('Admin authenticated successfully', 'success');
    showDashboard();
  } catch (err) {
    errorEl.textContent = err.message || 'Invalid admin credentials';
    errorEl.classList.remove('hidden');
  } finally {
    btn.disabled = false;
  }
}

function handleAdminLogout() {
  state.token = null;
  state.adminProfile = null;
  localStorage.removeItem('digikhata_admin_token');
  showToast('Logged out of admin console', 'info');
  showLogin();
}

function handleUnauthorized() {
  state.token = null;
  localStorage.removeItem('digikhata_admin_token');
  showLogin();
  showToast('Session expired. Please log in again.', 'error');
}

// ============================================================================
// Navigation & Tab Switching
// ============================================================================

function toggleMobileSidebar(open) {
  const sidebar = document.getElementById('sidebar');
  const overlay = document.getElementById('sidebar-overlay');
  if (!sidebar || !overlay) return;

  const shouldOpen = (open !== undefined) ? open : !sidebar.classList.contains('open');
  if (shouldOpen) {
    sidebar.classList.add('open');
    overlay.classList.add('open');
    document.body.style.overflow = 'hidden';
  } else {
    sidebar.classList.remove('open');
    overlay.classList.remove('open');
    document.body.style.overflow = '';
  }
}

function switchTab(tabName) {
  toggleMobileSidebar(false);
  state.currentTab = tabName;

  // Update Nav buttons
  document.querySelectorAll('.nav-item').forEach(btn => btn.classList.remove('active'));
  const activeNav = document.getElementById(`nav-${tabName}`);
  if (activeNav) activeNav.classList.add('active');

  // Update Sections
  document.querySelectorAll('.tab-content').forEach(el => el.classList.remove('active'));
  const activeSection = document.getElementById(`tab-${tabName}`);
  if (activeSection) activeSection.classList.add('active');

  // Update Header titles
  const titleEl = document.getElementById('section-title');
  const subEl = document.getElementById('section-subtitle');

  if (tabName === 'analytics') {
    titleEl.textContent = 'Analytics Overview';
    subEl.textContent = 'Platform activity, active tenant distribution, and telemetry';
    loadAnalytics();
  } else if (tabName === 'users') {
    titleEl.textContent = 'Users & Business Owners';
    subEl.textContent = 'Directory of all accounts, tenant ownership, and access states';
    loadUsers(1);
  } else if (tabName === 'blacklist') {
    titleEl.textContent = 'Revoked Emails (Blacklist)';
    subEl.textContent = 'Hard-block emails from signing up, requesting OTPs, or logging in';
    loadBlacklist(1);
  } else if (tabName === 'releases') {
    titleEl.textContent = 'App Downloads';
    subEl.textContent = 'Latest Android build, iPhone install steps and the minimum supported build';
    loadReleases();
  } else if (tabName === 'audit') {
    titleEl.textContent = 'Administrative Audit Logs';
    subEl.textContent = 'Compliance trail recording every administrative decision';
    loadAuditLogs();
  }
}

function refreshCurrentTab() {
  switchTab(state.currentTab);
  showToast('Refreshed data', 'info');
}

// ============================================================================
// Analytics Overview
// ============================================================================

async function loadAnalytics() {
  try {
    const data = await apiRequest('/analytics/overview');
    const { summary, growth, business_types } = data;

    // Update KPIs
    document.getElementById('kpi-total-users').textContent = summary.total_users ?? 0;
    document.getElementById('kpi-active-users-sub').textContent = `${summary.active_users ?? 0} active, ${summary.suspended_users ?? 0} suspended`;
    document.getElementById('kpi-business-owners').textContent = summary.total_business_owners ?? 0;
    document.getElementById('kpi-total-businesses').textContent = summary.total_businesses ?? 0;
    document.getElementById('kpi-active-biz-sub').textContent = `${summary.active_businesses ?? 0} active businesses`;
    document.getElementById('kpi-revoked-count').textContent = summary.revoked_emails_count ?? 0;

    // Badges in sidebar
    document.getElementById('badge-users-count').textContent = summary.total_users ?? 0;
    document.getElementById('badge-revoked-count').textContent = summary.revoked_emails_count ?? 0;

    // Acquisition stats
    document.getElementById('growth-today').textContent = growth.signups_today ?? 0;
    document.getElementById('growth-7d').textContent = growth.signups_7d ?? 0;
    document.getElementById('growth-30d').textContent = growth.signups_30d ?? 0;

    // Platform Health
    const activePct = summary.total_users > 0 
      ? Math.round((summary.active_users / summary.total_users) * 100) 
      : 100;
    document.getElementById('health-pct').textContent = `${activePct}%`;
    document.getElementById('health-bar').style.width = `${activePct}%`;

    // Business categories
    const catContainer = document.getElementById('categories-container');
    catContainer.innerHTML = '';
    const entries = Object.entries(business_types || {});
    if (entries.length === 0) {
      catContainer.innerHTML = '<div class="user-cell-sub">No business categories recorded yet.</div>';
    } else {
      entries.forEach(([cat, count]) => {
        const row = document.createElement('div');
        row.className = 'category-row';
        row.innerHTML = `
          <span class="category-name">${escapeHtml(cat.replace('_', ' '))}</span>
          <span class="category-count">${count}</span>
        `;
        catContainer.appendChild(row);
      });
    }
  } catch (err) {
    showToast(err.message, 'error');
  }
  loadEncryptionStatus();
}

async function loadEncryptionStatus() {
  const container = document.getElementById('encryption-container');
  try {
    const s = await apiRequest('/system/encryption');
    const badge = (ok, good, bad) =>
      `<span class="badge ${ok ? 'badge-active' : 'badge-suspended'}">${ok ? good : bad}</span>`;
    const rows = [
      ['Encryption', badge(s.encryption_enabled, 'On', 'Off')],
      ['Key', badge(s.key_configured && s.key_valid, 'Valid', s.key_configured ? 'Invalid' : 'Missing')],
      ['Key origin', badge(!s.key_is_public_example, 'Private', 'Public example key, rotate it')],
      ['Rotation policy', `<span class="category-count">Every ${Number(s.rotation_interval_days)} days</span>`],
      ['In-place rotation', '<span class="badge badge-subtle">Needs a re-encryption migration</span>'],
    ];
    container.innerHTML = rows
      .map(([label, value]) => `<div class="category-row"><span class="category-name">${label}</span>${value}</div>`)
      .join('');
  } catch (err) {
    container.innerHTML = `<div class="user-cell-sub">${escapeHtml(err.message)}</div>`;
  }
}

// ============================================================================
// App Downloads
// ============================================================================

function androidDownloadUrl() {
  return `${window.location.origin}/api/v1/app/android/latest.apk`;
}

function formatBytes(bytes) {
  return `${(Number(bytes) / (1024 * 1024)).toFixed(1)} MB`;
}

async function copyText(text) {
  try {
    await navigator.clipboard.writeText(text);
    showToast('Link copied', 'success');
  } catch {
    showToast(text, 'info');
  }
}

async function loadReleases() {
  document.getElementById('ios-web-url').textContent = `${window.location.origin}/`;
  const container = document.getElementById('android-release-container');
  const body = document.getElementById('releases-table-body');
  const downloadBtn = document.getElementById('android-download-btn');
  const copyBtn = document.getElementById('android-copy-btn');
  try {
    const data = await apiRequest('/app-releases/android');
    const latest = data.latest;
    downloadBtn.classList.toggle('hidden', !latest);
    copyBtn.classList.toggle('hidden', !latest);
    if (latest) {
      const rows = [
        ['Version', `${escapeHtml(latest.version_name)} (build ${Number(latest.build_number)})`],
        ['Published', escapeHtml(new Date(latest.released_at).toLocaleString())],
        ['Size', formatBytes(latest.size_bytes)],
        ['Minimum build', String(Number(data.min_build_number))],
      ];
      if (latest.notes) rows.push(['Notes', escapeHtml(latest.notes)]);
      container.innerHTML = rows
        .map(([label, value]) => `<div class="category-row"><span class="category-name">${label}</span><span class="category-count">${value}</span></div>`)
        .join('');
    } else {
      container.innerHTML = '<div class="user-cell-sub">No build published yet. Push a version tag such as v1.0.1 and the release workflow builds and uploads one.</div>';
    }

    const input = document.getElementById('min-build-input');
    input.value = data.min_build_number;
    input.max = latest ? latest.build_number : 0;
    document.getElementById('min-build-hint').textContent = latest
      ? `Current minimum: build ${Number(data.min_build_number)}. Set it to ${Number(latest.build_number)} to make everyone move to ${latest.version_name}.`
      : 'Publish a build first.';

    const history = data.history || [];
    body.innerHTML = history.length
      ? history.map(r => `
          <tr>
            <td>${escapeHtml(r.version_name)}</td>
            <td>${Number(r.build_number)}</td>
            <td>${formatBytes(r.size_bytes)}</td>
            <td>${escapeHtml(new Date(r.released_at).toLocaleString())}</td>
            <td><code title="${escapeHtml(r.sha256)}">${escapeHtml(r.sha256.slice(0, 12))}</code></td>
            <td class="text-right">${r.download_url
              ? `<a class="btn btn-secondary btn-xs" href="${escapeHtml(r.download_url)}" download>Download</a>`
              : '<span class="badge badge-subtle">Removed</span>'}</td>
          </tr>`).join('')
      : '<tr><td colspan="6" class="loading-cell">No builds yet.</td></tr>';
  } catch (err) {
    container.innerHTML = `<div class="user-cell-sub">${escapeHtml(err.message)}</div>`;
    body.innerHTML = '<tr><td colspan="6" class="loading-cell">Could not load builds.</td></tr>';
  }
}

async function handleMinBuildSubmit(event) {
  event.preventDefault();
  const value = Number(document.getElementById('min-build-input').value);
  try {
    await apiRequest('/app-releases/android/minimum', {
      method: 'PUT',
      body: JSON.stringify({ min_build_number: value }),
    });
    showToast(`Minimum build set to ${value}`, 'success');
    loadReleases();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================================
// User & Business Owner Management
// ============================================================================

function handleUserSearch(event) {
  clearTimeout(state.searchDebounceTimer);
  state.searchDebounceTimer = setTimeout(() => {
    state.users.search = event.target.value.trim();
    loadUsers(1);
  }, 350);
}

async function loadUsers(page = 1) {
  state.users.page = page;
  state.users.roleFilter = document.getElementById('user-role-filter').value;
  state.users.statusFilter = document.getElementById('user-status-filter').value;

  const tbody = document.getElementById('users-table-body');
  tbody.innerHTML = '<tr><td colspan="6" class="loading-cell">Loading accounts...</td></tr>';

  const params = new URLSearchParams({
    page: state.users.page,
    limit: state.users.limit,
  });
  if (state.users.search) params.set('search', state.users.search);
  if (state.users.roleFilter) params.set('role_filter', state.users.roleFilter);
  if (state.users.statusFilter) params.set('status_filter', state.users.statusFilter);

  try {
    const data = await apiRequest(`/users?${params.toString()}`);
    state.users.totalPages = data.total_pages;
    state.users.total = data.total;

    tbody.innerHTML = '';
    if (data.users.length === 0) {
      tbody.innerHTML = '<tr><td colspan="6" class="loading-cell">No matching users found.</td></tr>';
    } else {
      data.users.forEach(user => {
        const tr = document.createElement('tr');
        
        // Businesses pills
        let bizHtml = '<span class="user-cell-sub">None</span>';
        if (user.businesses && user.businesses.length > 0) {
          bizHtml = user.businesses.map(b => 
            `<span class="business-tag">${escapeHtml(b.name)} <small>(${escapeHtml(b.role)})</small></span>`
          ).join('');
        }

        // Role badge
        const roleBadge = user.is_owner 
          ? '<span class="badge badge-owner">Owner</span>' 
          : '<span class="badge badge-staff">Staff / User</span>';

        // Status badge
        const statusBadge = user.is_active 
          ? '<span class="badge badge-active">Active</span>' 
          : '<span class="badge badge-suspended">Suspended</span>';

        // Date format
        const createdStr = user.created_at ? new Date(user.created_at).toLocaleDateString() : '--';

        tr.innerHTML = `
          <td>
            <div class="user-cell">
              <span class="user-cell-email">${escapeHtml(user.email)}</span>
              <span class="user-cell-sub">${escapeHtml(user.name || '')} ${user.phone ? `&bull; ${escapeHtml(user.phone)}` : ''}</span>
            </div>
          </td>
          <td>${roleBadge}</td>
          <td>${bizHtml}</td>
          <td>${statusBadge}</td>
          <td><span class="user-cell-sub">${createdStr}</span></td>
          <td class="text-right">
            <div class="action-btn-group">
              <button class="btn btn-secondary btn-xs" onclick="inspectUser(${jsArg(user.id)})" title="Inspect details">Inspect</button>
              <button class="btn btn-secondary btn-xs" onclick="promptToggleUserStatus(${jsArg(user.id)}, ${jsArg(user.email)}, ${!user.is_active})">
                ${user.is_active ? 'Suspend' : 'Activate'}
              </button>
              <button class="btn btn-danger btn-xs" onclick="promptDeleteUser(${jsArg(user.id)}, ${jsArg(user.email)})">Delete</button>
            </div>
          </td>
        `;
        tbody.appendChild(tr);
      });
    }

    // Update pagination
    const start = data.total > 0 ? (state.users.page - 1) * state.users.limit + 1 : 0;
    const end = Math.min(state.users.page * state.users.limit, data.total);
    document.getElementById('users-page-info').textContent = `Showing ${start} - ${end} of ${data.total} accounts`;
    document.getElementById('users-prev-btn').disabled = state.users.page <= 1;
    document.getElementById('users-next-btn').disabled = state.users.page >= state.users.totalPages;
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function changeUserPage(direction) {
  const target = state.users.page + direction;
  if (target >= 1 && target <= state.users.totalPages) {
    loadUsers(target);
  }
}

// User Details Modal
async function inspectUser(userId) {
  try {
    const user = await apiRequest(`/users/${userId}`);
    document.getElementById('modal-user-title').textContent = user.name ? `${user.name} (${user.email})` : user.email;
    document.getElementById('modal-user-subtitle').textContent = `User ID: ${user.id} • Created: ${user.created_at ? new Date(user.created_at).toLocaleString() : '--'}`;

    let bizSection = '<p class="user-cell-sub">No businesses associated.</p>';
    if (user.businesses && user.businesses.length > 0) {
      bizSection = user.businesses.map(b => `
        <div class="category-row mb-2">
          <div>
            <strong>${escapeHtml(b.name)}</strong>
            <span class="business-tag">${escapeHtml(b.business_type || 'business')}</span>
          </div>
          <span class="badge ${b.role === 'owner' ? 'badge-owner' : 'badge-staff'}">${escapeHtml(b.role)}</span>
        </div>
      `).join('');
    }

    let devSection = '<p class="user-cell-sub">No paired devices recorded.</p>';
    if (user.devices && user.devices.length > 0) {
      devSection = user.devices.map(d => `
        <div class="category-row mb-2">
          <span>${escapeHtml(d.device_name || 'Device')} <small class="text-muted">(${escapeHtml(d.device_id)})</small></span>
          <span class="badge ${d.is_active ? 'badge-active' : 'badge-suspended'}">${d.is_active ? 'Active' : 'Offline'}</span>
        </div>
      `).join('');
    }

    const content = `
      <div class="user-detail-row">
        <span class="user-detail-label">Email Address:</span>
        <span class="user-detail-val"><strong>${escapeHtml(user.email)}</strong> ${user.is_revoked ? '<span class="badge badge-danger">Revoked / Blacklisted</span>' : ''}</span>
      </div>
      <div class="user-detail-row">
        <span class="user-detail-label">Account Status:</span>
        <span class="user-detail-val">${user.is_active ? '<span class="badge badge-active">Active</span>' : '<span class="badge badge-suspended">Suspended</span>'}</span>
      </div>
      <div class="user-detail-row">
        <span class="user-detail-label">Phone:</span>
        <span class="user-detail-val">${escapeHtml(user.phone || 'Not provided')}</span>
      </div>
      <div class="user-detail-row">
        <span class="user-detail-label">Last Login:</span>
        <span class="user-detail-val">${user.last_login_at ? new Date(user.last_login_at).toLocaleString() : 'Never logged in'}</span>
      </div>
      <div class="user-detail-row">
        <span class="user-detail-label">Language:</span>
        <span class="user-detail-val">${escapeHtml(user.language_preference || 'en')}</span>
      </div>
      <h4 class="mt-3 mb-2">Tenancies & Businesses (${user.businesses ? user.businesses.length : 0})</h4>
      ${bizSection}
      <h4 class="mt-3 mb-2">Authorized Devices (${user.devices ? user.devices.length : 0})</h4>
      ${devSection}
    `;

    document.getElementById('modal-user-content').innerHTML = content;
    document.getElementById('user-details-modal').classList.remove('hidden');
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function closeUserDetailsModal() {
  document.getElementById('user-details-modal').classList.add('hidden');
}

// User Actions: Toggle Active Status
function promptToggleUserStatus(userId, email, newStatus) {
  const actionText = newStatus ? 'Activate' : 'Suspend';
  openConfirmModal({
    title: `${actionText} Account Access`,
    message: `Are you sure you want to ${actionText.toLowerCase()} access for <strong>${escapeHtml(email)}</strong>? ${!newStatus ? 'All active login sessions will be evicted immediately.' : ''}`,
    btnText: actionText,
    btnClass: newStatus ? 'btn-primary' : 'btn-danger',
    requireTypeWord: false,
    action: async () => {
      try {
        const res = await apiRequest(`/users/${userId}/toggle-status`, {
          method: 'POST',
          body: JSON.stringify({ is_active: newStatus }),
        });
        showToast(res.message, 'success');
        loadUsers(state.users.page);
        loadAnalytics();
      } catch (err) {
        showToast(err.message, 'error');
      }
    }
  });
}

// User Actions: Delete User Everywhere from DB
function promptDeleteUser(userId, email) {
  openConfirmModal({
    title: 'Purge User Everywhere from Database',
    message: `You are about to permanently delete user <strong>${escapeHtml(email)}</strong> everywhere from the database.<br><br><span style="color: var(--danger-color, #e53e3e); font-weight: 600;">Irreversible Action:</span> All associated businesses, ledgers, transactions, inventory items, devices, and active sessions will be permanently purged.<br><br>To proceed, please type <strong>CONFIRM</strong>.`,
    btnText: 'Delete Everywhere',
    btnClass: 'btn-danger',
    requireTypeWord: true,
    matchWord: 'CONFIRM',
    action: async () => {
      try {
        const res = await apiRequest(`/users/${userId}?hard_delete=true`, {
          method: 'DELETE',
        });
        showToast(res.message, 'success');
        loadUsers(state.users.page);
        loadAnalytics();
      } catch (err) {
        showToast(err.message, 'error');
      }
    }
  });
}

// ============================================================================
// Revoked Emails (Blacklist) Management
// ============================================================================

function handleBlacklistSearch(event) {
  clearTimeout(state.searchDebounceTimer);
  state.searchDebounceTimer = setTimeout(() => {
    state.blacklist.search = event.target.value.trim();
    loadBlacklist(1);
  }, 350);
}

async function loadBlacklist(page = 1) {
  state.blacklist.page = page;
  const tbody = document.getElementById('blacklist-table-body');
  tbody.innerHTML = '<tr><td colspan="5" class="loading-cell">Loading revoked list...</td></tr>';

  const params = new URLSearchParams({
    page: state.blacklist.page,
    limit: state.blacklist.limit,
  });
  if (state.blacklist.search) params.set('search', state.blacklist.search);

  try {
    const data = await apiRequest(`/revoked-emails?${params.toString()}`);
    state.blacklist.totalPages = data.total_pages;
    state.blacklist.total = data.total;

    tbody.innerHTML = '';
    if (data.revoked_emails.length === 0) {
      tbody.innerHTML = '<tr><td colspan="5" class="loading-cell">No emails currently blacklisted.</td></tr>';
    } else {
      data.revoked_emails.forEach(item => {
        const tr = document.createElement('tr');
        const dateStr = item.created_at ? new Date(item.created_at).toLocaleString() : '--';
        tr.innerHTML = `
          <td><strong>${escapeHtml(item.email)}</strong></td>
          <td><span class="user-cell-sub">${escapeHtml(item.reason || 'Restricted by admin')}</span></td>
          <td><span class="badge badge-subtle">${escapeHtml(item.revoked_by || 'admin')}</span></td>
          <td><span class="user-cell-sub">${dateStr}</span></td>
          <td class="text-right">
            <button class="btn btn-secondary btn-xs" onclick="promptUnrevokeEmail(${jsArg(item.email)})">
              Restore / Unblock
            </button>
          </td>
        `;
        tbody.appendChild(tr);
      });
    }

    const start = data.total > 0 ? (state.blacklist.page - 1) * state.blacklist.limit + 1 : 0;
    const end = Math.min(state.blacklist.page * state.blacklist.limit, data.total);
    document.getElementById('blacklist-page-info').textContent = `Showing ${start} - ${end} of ${data.total} revoked emails`;
    document.getElementById('bl-prev-btn').disabled = state.blacklist.page <= 1;
    document.getElementById('bl-next-btn').disabled = state.blacklist.page >= state.blacklist.totalPages;
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function changeBlacklistPage(direction) {
  const target = state.blacklist.page + direction;
  if (target >= 1 && target <= state.blacklist.totalPages) {
    loadBlacklist(target);
  }
}

async function handleRevokeEmailSubmit(event) {
  event.preventDefault();
  const emailInput = document.getElementById('revoke-email-input');
  const reasonInput = document.getElementById('revoke-reason-input');

  const email = emailInput.value.trim();
  const reason = reasonInput.value.trim();

  if (!email) return;

  try {
    const res = await apiRequest('/revoked-emails', {
      method: 'POST',
      body: JSON.stringify({ email, reason }),
    });

    showToast(res.message, 'success');
    emailInput.value = '';
    reasonInput.value = '';
    loadBlacklist(1);
    loadAnalytics();
  } catch (err) {
    showToast(err.message, 'error');
  }
}

function promptUnrevokeEmail(email) {
  openConfirmModal({
    title: 'Unblock Email Address',
    message: `Restore signup and signin access for <strong>${escapeHtml(email)}</strong>?`,
    btnText: 'Restore Access',
    btnClass: 'btn-primary',
    requireTypeWord: false,
    action: async () => {
      try {
        const res = await apiRequest(`/revoked-emails/${encodeURIComponent(email)}`, {
          method: 'DELETE',
        });
        showToast(res.message, 'success');
        loadBlacklist(state.blacklist.page);
        loadAnalytics();
      } catch (err) {
        showToast(err.message, 'error');
      }
    }
  });
}

// ============================================================================
// Administrative Audit Logs
// ============================================================================

async function loadAuditLogs() {
  const tbody = document.getElementById('audit-table-body');
  tbody.innerHTML = '<tr><td colspan="6" class="loading-cell">Loading audit trail...</td></tr>';

  try {
    const data = await apiRequest('/audit-logs?limit=50');
    tbody.innerHTML = '';
    if (data.audit_logs.length === 0) {
      tbody.innerHTML = '<tr><td colspan="6" class="loading-cell">No administrative actions logged yet.</td></tr>';
    } else {
      data.audit_logs.forEach(log => {
        const tr = document.createElement('tr');
        const dateStr = log.timestamp ? new Date(log.timestamp).toLocaleString() : '--';
        const detailsStr = JSON.stringify(log.details || {});

        tr.innerHTML = `
          <td><span class="user-cell-sub">${dateStr}</span></td>
          <td><span class="badge badge-subtle"><strong>${escapeHtml(log.action)}</strong></span></td>
          <td>${escapeHtml(log.admin_username)}</td>
          <td>${escapeHtml(log.target_email || log.target_id || '--')}</td>
          <td><code>${escapeHtml(log.ip_address || 'local')}</code></td>
          <td><span class="user-cell-sub" title="${escapeHtml(detailsStr)}">${escapeHtml(detailsStr.slice(0, 50))}${detailsStr.length > 50 ? '...' : ''}</span></td>
        `;
        tbody.appendChild(tr);
      });
    }
  } catch (err) {
    showToast(err.message, 'error');
  }
}

// ============================================================================
// Confirmation Modal System
// ============================================================================

function openConfirmModal(config) {
  state.pendingConfirmAction = config.action;
  document.getElementById('confirm-modal-title').textContent = config.title || 'Confirm Action';
  document.getElementById('confirm-modal-message').innerHTML = config.message || 'Are you sure?';

  const actionBtn = document.getElementById('confirm-modal-action-btn');
  actionBtn.textContent = config.btnText || 'Confirm';
  actionBtn.className = `btn ${config.btnClass || 'btn-danger'}`;

  const typedContainer = document.getElementById('confirm-typed-container');
  const typedInput = document.getElementById('confirm-typed-input');
  typedInput.value = '';

  if (config.requireTypeWord) {
    typedContainer.classList.remove('hidden');
    document.getElementById('confirm-match-word').textContent = config.matchWord || 'CONFIRM';
    actionBtn.disabled = true;
  } else {
    typedContainer.classList.add('hidden');
    actionBtn.disabled = false;
  }

  document.getElementById('confirm-modal').classList.remove('hidden');
}

function validateConfirmInput() {
  const input = document.getElementById('confirm-typed-input').value.trim();
  const word = document.getElementById('confirm-match-word').textContent.trim();
  const btn = document.getElementById('confirm-modal-action-btn');
  btn.disabled = (input.toUpperCase() !== word.toUpperCase());
}

async function executeConfirmedAction() {
  if (state.pendingConfirmAction) {
    const fn = state.pendingConfirmAction;
    closeConfirmModal();
    await fn();
  }
}

function closeConfirmModal() {
  state.pendingConfirmAction = null;
  document.getElementById('confirm-modal').classList.add('hidden');
}

// ============================================================================
// Toast Notifications & Helpers
// ============================================================================

function showToast(message, type = 'info') {
  const container = document.getElementById('toast-container');
  const toast = document.createElement('div');
  toast.className = `toast ${type === 'success' ? 'toast-success' : type === 'error' ? 'toast-error' : ''}`;
  toast.textContent = message;

  container.appendChild(toast);
  setTimeout(() => {
    toast.style.opacity = '0';
    toast.style.transform = 'translateX(100%)';
    setTimeout(() => toast.remove(), 250);
  }, 3500);
}

// An inline handler's attribute is HTML-decoded before it runs as script, so
// a value must be a JS literal first and HTML-escaped second; escaping alone
// lets an apostrophe in an email end the string.
function jsArg(value) {
  return escapeHtml(JSON.stringify(value ?? null));
}

function escapeHtml(str) {
  if (!str) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}
