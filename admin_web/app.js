(() => {
  const STORAGE_URL_KEY = 'yalla_admin_supabase_url';
  const STORAGE_KEY_KEY = 'yalla_admin_supabase_anon_key';

  const state = {
    sb: null,
    user: null,
    restaurants: [],
    requests: [],
    transactions: [],
    settings: null,
    activeTab: 'requests',
    reqFilter: 'pending',
    restFilter: 'all',
    txFilter: 'all',
    rejectingId: null,
    adjustingRestId: null,
  };

  const $ = (id) => document.getElementById(id);

  function cfg() {
    const base = window.YALLA_ADMIN_CONFIG || {};
    return {
      url: (localStorage.getItem(STORAGE_URL_KEY) || base.SUPABASE_URL || '').trim(),
      key: (localStorage.getItem(STORAGE_KEY_KEY) || base.SUPABASE_ANON_KEY || '').trim(),
      adminEmail: (base.ADMIN_EMAIL || 'dev@anahamza.com').trim().toLowerCase(),
    };
  }

  function initSupabase() {
    const c = cfg();
    $('cfg-url').value = c.url;
    $('cfg-key').value = c.key;
    if (!c.url || !c.key) {
      state.sb = null;
      $('config-details').open = true;
      return false;
    }
    state.sb = window.supabase.createClient(c.url, c.key);
    return true;
  }

  function toast(message, type = 'info') {
    const el = document.createElement('div');
    el.className = `toast ${type}`;
    el.textContent = message;
    $('toast-container').appendChild(el);
    setTimeout(() => el.remove(), 3800);
  }

  function money(v) {
    const n = Number(v || 0);
    return `${n % 1 === 0 ? n.toFixed(0) : n.toFixed(2)} د.م`;
  }

  function formatDate(iso) {
    if (!iso) return '—';
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return '—';
    return d.toLocaleString('ar-MA', {
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
    });
  }

  function restName(id) {
    const r = state.restaurants.find((x) => x.id === id);
    return r ? r.name : 'مطعم';
  }

  function esc(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function showLogin(errMsg = '') {
    $('dashboard-view').classList.add('hidden');
    $('login-view').classList.remove('hidden');
    const err = $('login-error');
    if (errMsg) {
      err.textContent = errMsg;
      err.classList.remove('hidden');
    } else {
      err.classList.add('hidden');
    }
  }

  function showDashboard() {
    $('login-view').classList.add('hidden');
    $('dashboard-view').classList.remove('hidden');
    $('admin-email-badge').textContent = state.user?.email || cfg().adminEmail;
  }

  async function ensureAdminSession(session) {
    if (!session || !session.user) {
      showLogin();
      return false;
    }
    const email = (session.user.email || '').toLowerCase();
    if (email !== cfg().adminEmail) {
      await state.sb.auth.signOut();
      showLogin('غير مصرح لهذا الحساب بالدخول إلى لوحة الإدارة.');
      return false;
    }
    state.user = session.user;
    showDashboard();
    await loadAllData();
    return true;
  }

  async function loadAllData() {
    if (!state.sb) return;
    try {
      const [restRes, reqRes, txRes, setRes] = await Promise.all([
        state.sb.from('restaurants').select('*').order('created_at', { ascending: false }),
        state.sb.from('wallet_topup_requests').select('*').order('created_at', { ascending: false }),
        state.sb.from('wallet_transactions').select('*').order('created_at', { ascending: false }).limit(250),
        state.sb.from('platform_settings').select('*').eq('id', 1).maybeSingle(),
      ]);

      if (restRes.error) throw restRes.error;
      if (reqRes.error) throw reqRes.error;
      if (txRes.error) throw txRes.error;
      if (setRes.error) throw setRes.error;

      state.restaurants = restRes.data || [];
      state.requests = reqRes.data || [];
      state.transactions = txRes.data || [];
      state.settings = setRes.data || {
        commission_percent: 5,
        min_active_balance: 30,
        min_topup_amount: 100,
        bank_account_holder: 'MONSIEUR HAMZA SAADI',
        bank_name: 'CIH Bank',
        bank_account_number: '3684002211024200',
        bank_rib: '230 374 3684002211024200 25',
        bank_iban: 'MA64 2303 7436 8400 2211 0242 0025',
        bank_swift: 'CIHMMAMC',
        support_whatsapp: '+212623422858',
      };

      renderAll();
    } catch (e) {
      toast(e.message || 'تعذر تحميل البيانات من Supabase', 'error');
    }
  }

  function renderAll() {
    renderKpis();
    renderRequests();
    renderRestaurants();
    renderTransactions();
    fillSettingsForm();
  }

  function renderKpis() {
    const minActive = Number(state.settings?.min_active_balance ?? 30);
    const pending = state.requests.filter((r) => r.status === 'pending');
    const approved = state.requests.filter((r) => r.status === 'approved');
    const pendingSum = pending.reduce((s, r) => s + Number(r.amount || 0), 0);
    const approvedSum = approved.reduce((s, r) => s + Number(r.amount || 0), 0);
    const activeRests = state.restaurants.filter((r) => Number(r.wallet_balance || 0) > minActive);
    const pausedRests = state.restaurants.filter((r) => Number(r.wallet_balance || 0) <= minActive);
    const totalBalances = state.restaurants.reduce((s, r) => s + Number(r.wallet_balance || 0), 0);

    $('kpi-pending-count').textContent = pending.length;
    $('kpi-pending-amount').textContent = `${money(pendingSum)} بانتظار التأكيد`;
    $('kpi-approved-total').textContent = money(approvedSum);
    $('kpi-approved-count').textContent = `${approved.length} عملية مقبولة`;
    $('kpi-active-rests').textContent = activeRests.length;
    $('kpi-paused-rests').textContent = `${pausedRests.length} متوقف (≤ ${minActive} د.م)`;
    $('kpi-commission-rate').textContent = `${Number(state.settings?.commission_percent ?? 5)}%`;
    $('kpi-total-balances').textContent = `إجمالي الأرصدة: ${money(totalBalances)}`;

    const badge = $('tab-pending-badge');
    if (pending.length > 0) {
      badge.textContent = pending.length;
      badge.classList.remove('hidden');
    } else {
      badge.classList.add('hidden');
    }
  }

  function renderRequests() {
    const q = $('req-search').value.trim().toLowerCase();
    const list = state.requests.filter((r) => {
      if (state.reqFilter !== 'all' && r.status !== state.reqFilter) return false;
      if (q) {
        const hay = `${restName(r.restaurant_id)} ${r.bank_name} ${r.transfer_reference} ${r.notes}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    const container = $('requests-list');
    if (list.length === 0) {
      container.innerHTML = `<div class="empty-box">لا توجد طلبات تعبئة مطابقة حالياً.</div>`;
      return;
    }

    const labels = { pending: 'قيد المراجعة', approved: 'مقبول', rejected: 'مرفوض' };
    container.innerHTML = list.map((r) => `
      <article class="req-card">
        <div class="req-head">
          <div>
            <span class="req-title">${esc(restName(r.restaurant_id))}</span>
            <span class="status-pill status-${esc(r.status)}">${labels[r.status] || r.status}</span>
          </div>
          <span class="req-amount">${money(r.amount)}</span>
        </div>
        <div class="req-meta">
          <span>🏦 <strong>البنك:</strong> ${esc(r.bank_name)}</span>
          ${r.transfer_reference ? `<span>🔖 <strong>المرجع:</strong> ${esc(r.transfer_reference)}</span>` : ''}
          <span>🕒 ${formatDate(r.created_at)}</span>
          ${r.notes ? `<span>📝 ${esc(r.notes)}</span>` : ''}
          ${r.admin_note ? `<span style="color:var(--danger)"><strong>سبب الرفض:</strong> ${esc(r.admin_note)}</span>` : ''}
        </div>
        <div class="req-actions">
          ${r.receipt_url ? `<button class="btn btn-outline" data-view-receipt="${esc(r.receipt_url)}">🖼 عرض صورة الوصل</button>` : ''}
          ${r.status === 'pending' ? `
            <button class="btn btn-success" data-approve="${esc(r.id)}">✓ قبول وإضافة الرصيد</button>
            <button class="btn btn-danger-outline" data-reject="${esc(r.id)}">✕ رفض</button>
          ` : ''}
        </div>
      </article>
    `).join('');

    container.querySelectorAll('[data-view-receipt]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const url = btn.dataset.viewReceipt;
        $('receipt-preview-img').src = url;
        $('receipt-open-link').href = url;
        $('receipt-modal').classList.remove('hidden');
      });
    });

    container.querySelectorAll('[data-approve]').forEach((btn) => {
      btn.addEventListener('click', () => approveRequest(btn.dataset.approve, btn));
    });

    container.querySelectorAll('[data-reject]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const req = state.requests.find((x) => x.id === btn.dataset.reject);
        if (!req) return;
        state.rejectingId = req.id;
        $('reject-modal-info').textContent = `${restName(req.restaurant_id)} • ${money(req.amount)}`;
        $('reject-reason').value = '';
        $('reject-modal').classList.remove('hidden');
      });
    });
  }

  function renderRestaurants() {
    const minActive = Number(state.settings?.min_active_balance ?? 30);
    const q = $('rest-search').value.trim().toLowerCase();
    const list = state.restaurants.filter((r) => {
      const bal = Number(r.wallet_balance || 0);
      if (state.restFilter === 'active' && bal <= minActive) return false;
      if (state.restFilter === 'paused' && bal > minActive) return false;
      if (q) {
        const hay = `${r.name} ${r.phone} ${r.address}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    const tbody = $('restaurants-tbody');
    if (list.length === 0) {
      tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;color:var(--ink-2)">لا توجد مطاعم مطابقة.</td></tr>`;
      return;
    }

    tbody.innerHTML = list.map((r) => {
      const bal = Number(r.wallet_balance || 0);
      const isActive = bal > minActive;
      return `
        <tr>
          <td>
            <strong>${esc(r.name)}</strong>
            <div class="muted">${esc(r.address || '')}</div>
          </td>
          <td dir="ltr" style="text-align:right">${esc(r.phone || '—')}</td>
          <td>
            <span class="status-pill ${isActive ? 'status-active' : 'status-paused'}">
              ${isActive ? 'نشط للطلبات' : 'موقوف (≤ ' + minActive + ' د.م)'}
            </span>
          </td>
          <td><strong>${money(bal)}</strong></td>
          <td>
            <button class="btn btn-outline" data-adjust="${esc(r.id)}">تعديل الرصيد</button>
          </td>
        </tr>
      `;
    }).join('');

    tbody.querySelectorAll('[data-adjust]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const r = state.restaurants.find((x) => x.id === btn.dataset.adjust);
        if (!r) return;
        state.adjustingRestId = r.id;
        $('adjust-modal-info').textContent = `${r.name} • الرصيد الحالي: ${money(r.wallet_balance)}`;
        $('adjust-amount').value = '';
        $('adjust-reason').value = '';
        $('adjust-modal').classList.remove('hidden');
      });
    });
  }

  function renderTransactions() {
    const q = $('tx-search').value.trim().toLowerCase();
    const list = state.transactions.filter((t) => {
      if (state.txFilter !== 'all' && t.type !== state.txFilter) return false;
      if (q) {
        const hay = `${restName(t.restaurant_id)} ${t.description}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    const labels = { topup: 'تعبئة رصيد', commission: 'عمولة طلب', adjustment: 'تعديل يدوي' };
    const tbody = $('transactions-tbody');
    if (list.length === 0) {
      tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:var(--ink-2)">لا توجد حركات مطابقة.</td></tr>`;
      return;
    }

    tbody.innerHTML = list.map((t) => {
      const amt = Number(t.amount || 0);
      const isCredit = amt >= 0;
      return `
        <tr>
          <td>${formatDate(t.created_at)}</td>
          <td><strong>${esc(restName(t.restaurant_id))}</strong></td>
          <td><span class="status-pill status-${esc(t.type)}">${labels[t.type] || t.type}</span></td>
          <td>${esc(t.description || '—')}</td>
          <td class="${isCredit ? 'text-credit' : 'text-debit'}">${isCredit ? '+' : ''}${money(amt)}</td>
          <td>${money(t.balance_after)}</td>
        </tr>
      `;
    }).join('');
  }

  function fillSettingsForm() {
    const s = state.settings;
    if (!s) return;
    $('s-commission').value = s.commission_percent ?? 5;
    $('s-min-active').value = s.min_active_balance ?? 30;
    $('s-min-topup').value = s.min_topup_amount ?? 100;
    $('s-whatsapp').value = s.support_whatsapp || '+212623422858';
    $('s-holder').value = s.bank_account_holder || 'MONSIEUR HAMZA SAADI';
    $('s-bank').value = s.bank_name || 'CIH Bank';
    $('s-account').value = s.bank_account_number || '3684002211024200';
    $('s-swift').value = s.bank_swift || 'CIHMMAMC';
    $('s-rib').value = s.bank_rib || '230 374 3684002211024200 25';
    $('s-iban').value = s.bank_iban || 'MA64 2303 7436 8400 2211 0242 0025';
  }

  async function approveRequest(id, btn) {
    if (!confirm('هل تأكدت من وصول التحويل البنكي؟ سيتم إضافة المبلغ فوراً إلى رصيد المطعم.')) return;
    btn.disabled = true;
    try {
      const { data, error } = await state.sb.rpc('admin_approve_topup_request', { p_request_id: id });
      if (error) throw error;
      toast(`تم قبول الطلب وإضافة الرصيد بنجاح (الرصيد الجديد: ${money(data)})`, 'success');
      await loadAllData();
    } catch (e) {
      toast(e.message || 'فشل قبول الطلب', 'error');
      btn.disabled = false;
    }
  }

  async function confirmReject() {
    if (!state.rejectingId) return;
    const btn = $('confirm-reject-btn');
    btn.disabled = true;
    try {
      const reason = $('reject-reason').value.trim() || 'تعذر التحقق من التحويل البنكي';
      const { error } = await state.sb.rpc('admin_reject_topup_request', {
        p_request_id: state.rejectingId,
        p_admin_note: reason,
      });
      if (error) throw error;
      $('reject-modal').classList.add('hidden');
      toast('تم رفض الطلب وإرسال إشعار للمطعم', 'success');
      await loadAllData();
    } catch (e) {
      toast(e.message || 'فشل رفض الطلب', 'error');
    } finally {
      btn.disabled = false;
    }
  }

  async function confirmAdjust() {
    if (!state.adjustingRestId) return;
    const delta = parseFloat($('adjust-amount').value);
    const reason = $('adjust-reason').value.trim() || 'تعديل رصيد من طرف الإدارة';
    if (Number.isNaN(delta) || delta === 0) {
      toast('يرجى إدخال مبلغ صحيح غير صفري', 'error');
      return;
    }
    const btn = $('confirm-adjust-btn');
    btn.disabled = true;
    try {
      const { data, error } = await state.sb.rpc('admin_adjust_restaurant_balance', {
        p_restaurant_id: state.adjustingRestId,
        p_delta: delta,
        p_reason: reason,
      });
      if (error) throw error;
      $('adjust-modal').classList.add('hidden');
      toast(`تم تحديث الرصيد بنجاح (الجديد: ${money(data)})`, 'success');
      await loadAllData();
    } catch (e) {
      toast(e.message || 'فشل تعديل الرصيد', 'error');
    } finally {
      btn.disabled = false;
    }
  }

  function exportCsv() {
    const rows = [
      ['التاريخ', 'المطعم', 'النوع', 'الوصف', 'المبلغ', 'الرصيد بعد الحركة'],
      ...state.transactions.map((t) => [
        formatDate(t.created_at),
        restName(t.restaurant_id),
        t.type,
        t.description || '',
        t.amount,
        t.balance_after,
      ]),
    ];
    const csv = '\uFEFF' + rows.map((r) => r.map((v) => `"${String(v).replace(/"/g, '""')}"`).join(',')).join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `yallaeat-wallet-ledger-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    toast('تم تصدير سجل الحركات بصيغة CSV', 'success');
  }

  // Event Listeners
  function bindEvents() {
    $('toggle-pass-btn').addEventListener('click', () => {
      const inp = $('login-password');
      inp.type = inp.type === 'password' ? 'text' : 'password';
    });

    $('save-cfg-btn').addEventListener('click', () => {
      const url = $('cfg-url').value.trim();
      const key = $('cfg-key').value.trim();
      if (!url || !key) {
        toast('يرجى إدخال SUPABASE_URL و SUPABASE_ANON_KEY', 'error');
        return;
      }
      localStorage.setItem(STORAGE_URL_KEY, url);
      localStorage.setItem(STORAGE_KEY_KEY, key);
      initSupabase();
      toast('تم حفظ إعدادات الاتصال بنجاح', 'success');
    });

    $('login-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      if (!state.sb && !initSupabase()) {
        showLogin('يرجى إدخال إعدادات Supabase أولاً من القسم بالأسفل.');
        return;
      }
      const email = $('login-email').value.trim().toLowerCase();
      const password = $('login-password').value;
      if (email !== cfg().adminEmail) {
        showLogin('غير مصرح لهذا البريد الإلكتروني بالدخول.');
        return;
      }
      const btn = $('login-btn');
      btn.disabled = true;
      $('login-error').classList.add('hidden');
      try {
        const { data, error } = await state.sb.auth.signInWithPassword({ email, password });
        if (error) throw error;
        await ensureAdminSession(data.session);
      } catch (err) {
        showLogin(err.message === 'Invalid login credentials' ? 'بيانات الدخول غير صحيحة.' : (err.message || 'فشل تسجيل الدخول'));
      } finally {
        btn.disabled = false;
      }
    });

    $('logout-btn').addEventListener('click', async () => {
      if (state.sb) await state.sb.auth.signOut();
      state.user = null;
      showLogin();
    });

    $('refresh-btn').addEventListener('click', () => loadAllData());
    $('export-btn').addEventListener('click', exportCsv);

    document.querySelectorAll('.tab').forEach((tab) => {
      tab.addEventListener('click', () => {
        document.querySelectorAll('.tab').forEach((t) => t.classList.remove('active'));
        document.querySelectorAll('.tab-panel').forEach((p) => p.classList.remove('active'));
        tab.classList.add('active');
        state.activeTab = tab.dataset.tab;
        $(`tab-${state.activeTab}`).classList.add('active');
      });
    });

    document.querySelectorAll('#req-filters .chip').forEach((c) => {
      c.addEventListener('click', () => {
        document.querySelectorAll('#req-filters .chip').forEach((x) => x.classList.remove('active'));
        c.classList.add('active');
        state.reqFilter = c.dataset.filter;
        renderRequests();
      });
    });
    $('req-search').addEventListener('input', renderRequests);

    document.querySelectorAll('#rest-filters .chip').forEach((c) => {
      c.addEventListener('click', () => {
        document.querySelectorAll('#rest-filters .chip').forEach((x) => x.classList.remove('active'));
        c.classList.add('active');
        state.restFilter = c.dataset.filter;
        renderRestaurants();
      });
    });
    $('rest-search').addEventListener('input', renderRestaurants);

    document.querySelectorAll('#tx-filters .chip').forEach((c) => {
      c.addEventListener('click', () => {
        document.querySelectorAll('#tx-filters .chip').forEach((x) => x.classList.remove('active'));
        c.classList.add('active');
        state.txFilter = c.dataset.filter;
        renderTransactions();
      });
    });
    $('tx-search').addEventListener('input', renderTransactions);

    $('settings-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const btn = $('save-settings-btn');
      btn.disabled = true;
      try {
        const payload = {
          commission_percent: parseFloat($('s-commission').value),
          min_active_balance: parseFloat($('s-min-active').value),
          min_topup_amount: parseFloat($('s-min-topup').value),
          support_whatsapp: $('s-whatsapp').value.trim(),
          bank_account_holder: $('s-holder').value.trim(),
          bank_name: $('s-bank').value.trim(),
          bank_account_number: $('s-account').value.trim(),
          bank_rib: $('s-rib').value.trim(),
          bank_iban: $('s-iban').value.trim(),
          bank_swift: $('s-swift').value.trim(),
          updated_at: new Date().toISOString(),
        };
        const { error } = await state.sb.from('platform_settings').update(payload).eq('id', 1);
        if (error) throw error;
        toast('تم حفظ الإعدادات وتحديثها في التطبيق فوراً', 'success');
        await loadAllData();
      } catch (err) {
        toast(err.message || 'فشل حفظ الإعدادات', 'error');
      } finally {
        btn.disabled = false;
      }
    });

    $('confirm-reject-btn').addEventListener('click', confirmReject);
    $('confirm-adjust-btn').addEventListener('click', confirmAdjust);

    document.querySelectorAll('[data-close]').forEach((el) => {
      el.addEventListener('click', () => {
        $(el.dataset.close).classList.add('hidden');
      });
    });
  }

  async function boot() {
    bindEvents();
    if (!initSupabase()) {
      showLogin();
      return;
    }
    const { data } = await state.sb.auth.getSession();
    await ensureAdminSession(data.session);
  }

  boot();
})();
