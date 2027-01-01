(() => {
  const STORAGE_URL_KEY = 'yalla_admin_supabase_url';
  const STORAGE_KEY_KEY = 'yalla_admin_supabase_anon_key';

  const TAB_TITLES = {
    requests: 'طلبات تعبئة الرصيد',
    restaurants: 'المطاعم والأرصدة',
    transactions: 'سجل الحركات المالية',
    referrals: 'مراجعة الدعوات',
    payouts: 'تسليم أرباح السائقين',
    cancellations: 'سجل الإلغاءات',
    reports: 'بلاغات المستخدمين',
    settings: 'إعدادات المنصة والبنك',
  };

  const state = {
    sb: null,
    user: null,
    restaurants: [],
    requests: [],
    transactions: [],
    allCommissions: [],
    cancellations: [],
    reports: [],
    referrals: [],
    payouts: [],
    profiles: [],
    payoutFilter: 'all',
    settings: null,
    activeTab: 'requests',
    reqFilter: 'pending',
    restFilter: 'all',
    txFilter: 'all',
    cancelFilter: 'all',
    reportFilter: 'all',
    refFilter: 'all',
    rejectingId: null,
    adjustingRestId: null,
    reviewingRequestId: null,
    receiptZoom: 1,
    receiptRotation: 0,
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
    setTimeout(() => el.remove(), 3600);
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
      const [restRes, reqRes, txRes, commRes, cancelRes, repRes, refRes, setRes, payoutRes, profRes] = await Promise.all([
        state.sb.from('restaurants').select('*').order('created_at', { ascending: false }),
        state.sb.from('wallet_topup_requests').select('*').order('created_at', { ascending: false }),
        state.sb.from('wallet_transactions').select('*').order('created_at', { ascending: false }).limit(300),
        state.sb.from('wallet_transactions').select('amount').eq('type', 'commission'),
        state.sb.from('order_cancellations').select('*').order('created_at', { ascending: false }).limit(200),
        state.sb.from('reports').select('*').order('created_at', { ascending: false }).limit(200),
        state.sb.from('referrals').select('*').order('created_at', { ascending: false }).limit(200),
        state.sb.from('platform_settings').select('*').eq('id', 1).maybeSingle(),
        state.sb.from('driver_payouts').select('*').order('requested_at', { ascending: false }).limit(200),
        state.sb.from('profiles').select('id, full_name, phone'),
      ]);

      if (restRes.error) throw restRes.error;
      if (reqRes.error) throw reqRes.error;
      if (txRes.error) throw txRes.error;
      if (setRes.error) throw setRes.error;

      state.restaurants = restRes.data || [];
      state.requests = reqRes.data || [];
      state.transactions = txRes.data || [];
      state.allCommissions = commRes.data || [];
      state.cancellations = cancelRes.data || [];
      state.reports = repRes.data || [];
      state.referrals = refRes.data || [];
      state.payouts = payoutRes.data || [];
      state.profiles = profRes.data || [];
      state.settings = setRes.data || {
        commission_percent: 15,
        min_active_balance: 20,
        min_delivery_fee: 15,
        min_topup_amount: 100,
        bank_account_holder: 'MONSIEUR HAMZA SAADI',
        bank_name: 'CIH Bank',
        bank_account_number: '3684002211024200',
        bank_rib: '230 374 3684002211024200 25',
        bank_iban: 'MA64 2303 7436 8400 2211 0242 0025',
        bank_swift: 'CIHMMAMC',
        support_whatsapp: '+212623422858',
      };

      const lu = $('last-updated');
      if (lu) {
        lu.textContent = `آخر تحديث: ${new Date().toLocaleTimeString('ar-MA', { hour: '2-digit', minute: '2-digit' })}`;
      }

      renderAll();
    } catch (e) {
      toast(e.message || 'تعذر تحميل البيانات من Supabase', 'error');
    }
  }

  function renderAll() {
    renderKpis();
    renderRequests();
    renderRestaurants();
    renderCancellations();
    renderReports();
    renderReferrals();
    renderTransactions();
    renderPayouts();
    fillSettingsForm();
  }

  function renderKpis() {
    const minActive = Number(state.settings?.min_active_balance ?? 20);
    const commRate = Number(state.settings?.commission_percent ?? 15);
    const minDelivery = Number(state.settings?.min_delivery_fee ?? 15);

    // 1. مداخيلي: exact sum of deducted commissions (never includes restaurant wallet float)
    const myRevenue = state.allCommissions.reduce((s, t) => s + Math.abs(Number(t.amount || 0)), 0);
    // 2. أرصدة المطاعم: money still owned by partner restaurants
    const restaurantBalances = state.restaurants.reduce((s, r) => s + Number(r.wallet_balance || 0), 0);
    const positiveBalanceCount = state.restaurants.filter((r) => Number(r.wallet_balance || 0) > 0).length;

    const pending = state.requests.filter((r) => r.status === 'pending');
    const approved = state.requests.filter((r) => r.status === 'approved');
    const pendingSum = pending.reduce((s, r) => s + Number(r.amount || 0), 0);
    const approvedSum = approved.reduce((s, r) => s + Number(r.amount || 0), 0);
    const activeRests = state.restaurants.filter((r) => Number(r.wallet_balance || 0) > minActive);
    const lowRests = state.restaurants.filter((r) => Number(r.wallet_balance || 0) <= minActive);

    $('kpi-my-revenue').textContent = money(myRevenue);
    $('kpi-commission-count').textContent = `${state.allCommissions.length} عملية اقتطاع عمولة`;
    $('kpi-commission-rate-inline').textContent = `النسبة: ${commRate}%`;

    $('kpi-restaurant-balances').textContent = money(restaurantBalances);
    $('kpi-balances-count').textContent = `${positiveBalanceCount} مطعم برصيد موجب`;
    $('kpi-low-balance-note').textContent = `تنبيه عند ≤ ${minActive} د.م`;

    $('kpi-pending-count').textContent = pending.length;
    $('kpi-pending-amount').textContent = money(pendingSum);
    $('kpi-approved-total').textContent = money(approvedSum);
    $('kpi-approved-count').textContent = `${approved.length} عملية مقبولة`;
    $('kpi-active-rests').textContent = activeRests.length;
    $('kpi-paused-rests').textContent = `${lowRests.length} برصيد منخفض`;
    $('kpi-commission-rate').textContent = `${commRate}%`;
    $('kpi-min-delivery-sub').textContent = `أقل توصيل: ${minDelivery} د.م`;

    toggleBadge('tab-pending-badge', pending.length);
    toggleBadge('tab-cancels-badge', state.cancellations.length);
    toggleBadge('tab-reports-badge', state.reports.filter((r) => r.status === 'open').length);
    toggleBadge('tab-referrals-badge', state.referrals.filter((r) => r.status === 'awaiting_review').length);
    toggleBadge('tab-payouts-badge', state.payouts.filter((p) => p.status === 'pending').length);
  }

  function toggleBadge(id, count) {
    const el = $(id);
    if (!el) return;
    if (count > 0) {
      el.textContent = count;
      el.classList.remove('hidden');
    } else {
      el.classList.add('hidden');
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
          <div class="req-title-group">
            <span class="req-title">${esc(restName(r.restaurant_id))}</span>
            <span class="status-pill status-${esc(r.status)}">${labels[r.status] || r.status}</span>
          </div>
          <span class="req-amount">${money(r.amount)}</span>
        </div>
        <div class="req-meta">
          <span><strong>البنك:</strong> ${esc(r.bank_name)}</span>
          ${r.transfer_reference ? `<span><strong>المرجع:</strong> <span class="num">${esc(r.transfer_reference)}</span></span>` : ''}
          <span><strong>التاريخ:</strong> ${formatDate(r.created_at)}</span>
          ${r.notes ? `<span><strong>ملاحظات:</strong> ${esc(r.notes)}</span>` : ''}
          ${r.admin_note ? `<span style="color:var(--danger)"><strong>سبب الرفض:</strong> ${esc(r.admin_note)}</span>` : ''}
        </div>
        ${r.receipt_url ? `
          <div class="receipt-thumb-row">
            <img src="${esc(r.receipt_url)}" alt="وصل التحويل" class="receipt-thumb" data-review-req="${esc(r.id)}" loading="lazy" />
            <div>
              <strong style="font-size:13px">وصل التحويل البنكي مرفق</strong>
              <div class="muted">اضغط على الصورة للمعاينة والتكبير قبل الموافقة.</div>
            </div>
          </div>
        ` : `<div class="flag-note">لم يتم إرفاق صورة وصل لهذا الطلب</div>`}
        <div class="req-actions">
          ${r.receipt_url ? `<button class="btn btn-outline btn-sm" data-review-req="${esc(r.id)}">مراجعة الوصل</button>` : ''}
          ${r.status === 'pending' ? `
            <button class="btn btn-success btn-sm" data-approve="${esc(r.id)}">قبول وإضافة الرصيد</button>
            <button class="btn btn-danger-outline btn-sm" data-reject="${esc(r.id)}">رفض</button>
          ` : ''}
        </div>
      </article>
    `).join('');

    container.querySelectorAll('[data-review-req]').forEach((el) => {
      el.addEventListener('click', () => {
        const req = state.requests.find((x) => x.id === el.dataset.reviewReq);
        if (req) openReceiptReview(req);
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
        $('reject-modal-info').textContent = `${restName(req.restaurant_id)} — ${money(req.amount)}`;
        $('reject-reason').value = '';
        $('reject-modal').classList.remove('hidden');
      });
    });
  }

  function applyReceiptTransform() {
    $('receipt-preview-img').style.transform = `scale(${state.receiptZoom}) rotate(${state.receiptRotation}deg)`;
  }

  function openReceiptReview(req) {
    state.reviewingRequestId = req.id;
    state.receiptZoom = 1;
    state.receiptRotation = 0;

    const labels = { pending: 'قيد المراجعة', approved: 'مقبول', rejected: 'مرفوض' };
    $('receipt-review-meta').innerHTML = `
      <div><strong>المطعم:</strong> ${esc(restName(req.restaurant_id))}</div>
      <div><strong>المبلغ:</strong> <span class="num" style="font-weight:700">${money(req.amount)}</span></div>
      <div><strong>البنك:</strong> ${esc(req.bank_name)}</div>
      <div><strong>المرجع:</strong> ${esc(req.transfer_reference || '—')}</div>
      <div><strong>الحالة:</strong> ${labels[req.status] || req.status}</div>
      <div><strong>التاريخ:</strong> ${formatDate(req.created_at)}</div>
      ${req.notes ? `<div style="grid-column:1/-1"><strong>ملاحظات:</strong> ${esc(req.notes)}</div>` : ''}
    `;

    const img = $('receipt-preview-img');
    const errMsg = $('receipt-error-msg');
    errMsg.classList.add('hidden');
    img.classList.remove('hidden');
    img.onerror = () => {
      img.classList.add('hidden');
      errMsg.classList.remove('hidden');
    };
    img.src = req.receipt_url;
    $('receipt-open-link').href = req.receipt_url;
    applyReceiptTransform();

    const isPending = req.status === 'pending';
    $('receipt-approve-btn').classList.toggle('hidden', !isPending);
    $('receipt-reject-btn').classList.toggle('hidden', !isPending);
    $('receipt-modal').classList.remove('hidden');
  }

  function renderRestaurants() {
    const minActive = Number(state.settings?.min_active_balance ?? 20);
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
      tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:var(--ink-3)">لا توجد مطاعم مطابقة.</td></tr>`;
      return;
    }

    const maxCancels = Number(state.settings?.max_restaurant_cancellations ?? 5);
    tbody.innerHTML = list.map((r) => {
      const bal = Number(r.wallet_balance || 0);
      const banned = Boolean(r.is_banned);
      const trialEnd = r.trial_ends_at ? new Date(r.trial_ends_at) : null;
      const inTrial = trialEnd && trialEnd.getTime() > Date.now();
      const trialDays = inTrial ? Math.max(1, Math.ceil((trialEnd.getTime() - Date.now()) / 86400000)) : 0;
      const isActive = !banned && (inTrial || bal > minActive);
      const cancels = Number(r.cancel_count || 0);
      return `
        <tr>
          <td>
            <strong>${esc(r.name)}</strong>
            <div class="muted">${esc(r.address || '')}</div>
            ${banned && r.ban_reason ? `<div class="flag-note">${esc(r.ban_reason)}</div>` : ''}
          </td>
          <td dir="ltr" class="num" style="text-align:right">${esc(r.phone || '—')}</td>
          <td>
            <span class="status-pill ${banned ? 'status-paused' : (inTrial ? 'status-adjustment' : (isActive ? 'status-active' : 'status-paused'))}">
              ${banned ? 'محظور' : (inTrial ? 'فترة مجانية (' + trialDays + ' يوم)' : (isActive ? 'نشط' : 'رصيد منخفض'))}
            </span>
          </td>
          <td class="num">
            <strong style="color:${cancels >= maxCancels ? 'var(--danger)' : (cancels >= 3 ? 'var(--amber)' : 'inherit')}">${cancels} / ${maxCancels}</strong>
          </td>
          <td class="num"><strong>${money(bal)}</strong></td>
          <td>
            <div class="actions-cell">
              <button class="btn btn-outline btn-sm" data-adjust="${esc(r.id)}">تعديل الرصيد</button>
              <button class="btn btn-sm ${banned ? 'btn-success' : 'btn-danger-outline'}" data-toggle-ban="${esc(r.id)}" data-banned="${banned ? '1' : '0'}">
                ${banned ? 'فك الحظر' : 'حظر'}
              </button>
            </div>
          </td>
        </tr>
      `;
    }).join('');

    tbody.querySelectorAll('[data-adjust]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const r = state.restaurants.find((x) => x.id === btn.dataset.adjust);
        if (!r) return;
        state.adjustingRestId = r.id;
        $('adjust-modal-info').textContent = `${r.name} — الرصيد الحالي: ${money(r.wallet_balance)}`;
        $('adjust-amount').value = '';
        $('adjust-reason').value = '';
        $('adjust-modal').classList.remove('hidden');
      });
    });

    tbody.querySelectorAll('[data-toggle-ban]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const id = btn.dataset.toggleBan;
        const isCurrentlyBanned = btn.dataset.banned === '1';
        const r = state.restaurants.find((x) => x.id === id);
        if (!r) return;
        if (isCurrentlyBanned) {
          if (!confirm(`فك الحظر عن "${r.name}" وتصفير عداد الإلغاءات؟`)) return;
          try {
            const { error } = await state.sb.rpc('admin_set_restaurant_ban', {
              p_restaurant_id: id,
              p_banned: false,
              p_reason: '',
              p_reset_cancels: true,
            });
            if (error) throw error;
            toast('تم فك الحظر وتصفير عداد الإلغاءات', 'success');
            await loadAllData();
          } catch (e) {
            toast(e.message || 'فشل فك الحظر', 'error');
          }
        } else {
          const reason = prompt(`سبب حظر "${r.name}":`, 'مخالفة سياسة الإلغاء');
          if (reason === null) return;
          try {
            const { error } = await state.sb.rpc('admin_set_restaurant_ban', {
              p_restaurant_id: id,
              p_banned: true,
              p_reason: reason.trim() || 'محظور من طرف الإدارة',
              p_reset_cancels: false,
            });
            if (error) throw error;
            toast('تم حظر حساب المطعم', 'success');
            await loadAllData();
          } catch (e) {
            toast(e.message || 'فشل حظر المطعم', 'error');
          }
        }
      });
    });
  }

  function renderCancellations() {
    const q = $('cancel-search').value.trim().toLowerCase();
    const list = state.cancellations.filter((c) => {
      if (state.cancelFilter !== 'all' && c.cancelled_by_role !== state.cancelFilter) return false;
      if (q) {
        const hay = `${c.order_number} ${restName(c.restaurant_id)} ${c.reason} ${c.cancelled_by_role}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
    const roleLabels = { restaurant: 'المطعم', customer: 'الزبون', driver: 'عامل التوصيل', admin: 'الإدارة' };
    const tbody = $('cancellations-tbody');
    if (list.length === 0) {
      tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;color:var(--ink-3)">لا توجد إلغاءات مسجلة.</td></tr>`;
      return;
    }
    tbody.innerHTML = list.map((c) => `
      <tr>
        <td class="num">${formatDate(c.created_at)}</td>
        <td><strong class="num">${esc(c.order_number || '—')}</strong></td>
        <td>${esc(restName(c.restaurant_id))}</td>
        <td><span class="status-pill ${c.cancelled_by_role === 'restaurant' ? 'status-paused' : 'status-pending'}">${roleLabels[c.cancelled_by_role] || esc(c.cancelled_by_role)}</span></td>
        <td>${esc(c.reason)}</td>
      </tr>
    `).join('');
  }

  function renderReports() {
    const q = $('report-search').value.trim().toLowerCase();
    const list = state.reports.filter((r) => {
      if (state.reportFilter !== 'all' && r.status !== state.reportFilter) return false;
      if (q) {
        const hay = `${r.category} ${r.subject} ${r.description} ${r.contact_phone} ${r.reporter_role}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
    const roleLabels = { restaurant: 'مطعم', customer: 'زبون', driver: 'سائق' };
    const statusLabels = { open: 'مفتوح', in_review: 'قيد المراجعة', resolved: 'تم الحل', closed: 'مغلق' };
    const container = $('reports-list');
    if (list.length === 0) {
      container.innerHTML = `<div class="empty-box">لا توجد بلاغات مطابقة حالياً.</div>`;
      return;
    }
    container.innerHTML = list.map((r) => `
      <article class="req-card">
        <div class="req-head">
          <div class="req-title-group">
            <span class="req-title">${esc(r.subject || r.category || 'بلاغ')}</span>
            <span class="status-pill ${r.status === 'resolved' || r.status === 'closed' ? 'status-approved' : (r.status === 'in_review' ? 'status-adjustment' : 'status-paused')}">${statusLabels[r.status] || r.status}</span>
          </div>
          <span class="code-chip">${roleLabels[r.reporter_role] || esc(r.reporter_role)}</span>
        </div>
        <div class="req-meta">
          <span><strong>التصنيف:</strong> ${esc(r.category)}</span>
          ${r.contact_phone ? `<span dir="ltr" class="num">${esc(r.contact_phone)}</span>` : ''}
          <span>${formatDate(r.created_at)}</span>
        </div>
        <p style="margin:2px 0;font-size:13px;white-space:pre-wrap;color:var(--ink-2)">${esc(r.description)}</p>
        <div class="req-actions">
          <select data-report-status="${esc(r.id)}" style="max-width:190px">
            <option value="open" ${r.status === 'open' ? 'selected' : ''}>مفتوح</option>
            <option value="in_review" ${r.status === 'in_review' ? 'selected' : ''}>قيد المراجعة</option>
            <option value="resolved" ${r.status === 'resolved' ? 'selected' : ''}>تم الحل</option>
            <option value="closed" ${r.status === 'closed' ? 'selected' : ''}>مغلق</option>
          </select>
        </div>
      </article>
    `).join('');

    container.querySelectorAll('[data-report-status]').forEach((sel) => {
      sel.addEventListener('change', async () => {
        try {
          const { error } = await state.sb.from('reports').update({ status: sel.value }).eq('id', sel.dataset.reportStatus);
          if (error) throw error;
          toast('تم تحديث حالة البلاغ', 'success');
          await loadAllData();
        } catch (e) {
          toast(e.message || 'فشل تحديث البلاغ', 'error');
        }
      });
    });
  }

  function renderPayouts() {
    const container = $('payouts-list');
    if (!container) return;
    const list = state.payouts.filter((p) => state.payoutFilter === 'all' || p.status === state.payoutFilter);
    if (list.length === 0) {
      container.innerHTML = `<div class="empty-box">لا توجد طلبات تسليم أرباح مطابقة حالياً.</div>`;
      return;
    }
    const profileName = (id) => {
      const p = state.profiles.find((x) => x.id === id);
      return p ? p.full_name : 'سائق';
    };
    const profilePhone = (id) => {
      const p = state.profiles.find((x) => x.id === id);
      return p ? p.phone : '';
    };
    const labels = { pending: 'قيد المراجعة', paid: 'تم التسليم', rejected: 'مرفوض' };
    const pill = { pending: 'pending', paid: 'approved', rejected: 'rejected' };
    container.innerHTML = list.map((p) => `
      <article class="req-card">
        <div class="req-head">
          <div class="req-title-group">
            <span class="req-title">${esc(profileName(p.driver_id))}</span>
            <span class="status-pill status-${pill[p.status] || 'pending'}">${labels[p.status] || p.status}</span>
          </div>
          <span class="req-amount">${money(p.amount)}</span>
        </div>
        <div class="req-meta">
          <span><strong>هاتف السائق:</strong> <span class="num" dir="ltr">${esc(profilePhone(p.driver_id) || '—')}</span></span>
          <span><strong>تاريخ الطلب:</strong> ${formatDate(p.requested_at)}</span>
          ${p.processed_at ? `<span><strong>تاريخ المعالجة:</strong> ${formatDate(p.processed_at)}</span>` : ''}
          ${p.note ? `<span><strong>ملاحظة:</strong> ${esc(p.note)}</span>` : ''}
          ${p.admin_note ? `<span><strong>ملاحظة الإدارة:</strong> ${esc(p.admin_note)}</span>` : ''}
        </div>
        ${p.status === 'pending' ? `
          <div class="req-actions">
            <button class="btn btn-success btn-sm" data-payout-paid="${esc(p.id)}">تأكيد تسليم المبلغ</button>
            <button class="btn btn-danger-outline btn-sm" data-payout-reject="${esc(p.id)}">رفض الطلب</button>
          </div>
        ` : ''}
      </article>
    `).join('');

    container.querySelectorAll('[data-payout-paid]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const p = state.payouts.find((x) => x.id === btn.dataset.payoutPaid);
        if (!p) return;
        if (!confirm(`تأكيد تسليم ${money(p.amount)} إلى ${profileName(p.driver_id)}؟`)) return;
        btn.disabled = true;
        try {
          const { error } = await state.sb.rpc('admin_process_driver_payout', {
            p_payout_id: p.id,
            p_status: 'paid',
            p_admin_note: '',
          });
          if (error) throw error;
          toast('تم تأكيد تسليم أرباح السائق', 'success');
          await loadAllData();
        } catch (err) {
          toast(err.message || 'فشل معالجة الطلب', 'error');
        } finally {
          btn.disabled = false;
        }
      });
    });

    container.querySelectorAll('[data-payout-reject]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const p = state.payouts.find((x) => x.id === btn.dataset.payoutReject);
        if (!p) return;
        const reason = prompt('سبب رفض طلب تسليم الأرباح:');
        if (reason === null) return;
        btn.disabled = true;
        try {
          const { error } = await state.sb.rpc('admin_process_driver_payout', {
            p_payout_id: p.id,
            p_status: 'rejected',
            p_admin_note: reason.trim(),
          });
          if (error) throw error;
          toast('تم رفض طلب تسليم الأرباح', 'success');
          await loadAllData();
        } catch (err) {
          toast(err.message || 'فشل معالجة الطلب', 'error');
        } finally {
          btn.disabled = false;
        }
      });
    });
  }

  function renderTransactions() {
    const q = $('tx-search').value.trim().toLowerCase();
    const list = state.transactions.filter((t) => {
      if (state.txFilter !== 'all' && t.type !== state.txFilter) return false;
      if (q) {
        const hay = `${restName(t.restaurant_id)} ${t.description} ${t.order_number || ''}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });

    const labels = { topup: 'تعبئة رصيد', commission: 'عمولة', adjustment: 'تعديل يدوي' };
    const tbody = $('transactions-tbody');
    if (list.length === 0) {
      tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:var(--ink-3)">لا توجد حركات مطابقة.</td></tr>`;
      return;
    }

    tbody.innerHTML = list.map((t) => {
      const amt = Number(t.amount || 0);
      const isCredit = amt >= 0;
      const meta = [];
      if (t.order_number) meta.push(`طلب ${esc(t.order_number)}`);
      if (t.order_subtotal != null) meta.push(`ثمن الوجبات: ${money(t.order_subtotal)}`);
      if (t.commission_rate != null) meta.push(`النسبة: ${Number(t.commission_rate)}%`);
      return `
        <tr>
          <td class="num">${formatDate(t.created_at)}</td>
          <td><strong>${esc(restName(t.restaurant_id))}</strong></td>
          <td><span class="status-pill status-${esc(t.type)}">${labels[t.type] || t.type}</span></td>
          <td>
            <div>${esc(t.description || '—')}</div>
            ${meta.length > 0 ? `<div class="muted num">${meta.join(' • ')}</div>` : ''}
          </td>
          <td class="num ${isCredit ? 'text-credit' : 'text-debit'}">${isCredit ? '+' : ''}${money(amt)}</td>
          <td class="num">${money(t.balance_after)}</td>
        </tr>
      `;
    }).join('');
  }

  function renderReferrals() {
    const tbody = $('referrals-tbody');
    if (!tbody) return;
    const q = ($('ref-search')?.value || '').trim().toLowerCase();
    const list = state.referrals.filter((r) => {
      if (state.refFilter !== 'all' && r.status !== state.refFilter) return false;
      if (q) {
        const hay = `${restName(r.referred_restaurant_id)} ${r.referral_code} ${r.fraud_flags || ''}`.toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
    if (list.length === 0) {
      tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:var(--ink-3)">لا توجد دعوات مسجلة.</td></tr>`;
      return;
    }
    const statusMap = {
      pending: { cls: 'status-pending', label: 'بانتظار أول مبيعة' },
      awaiting_review: { cls: 'status-adjustment', label: 'بانتظار التحقق' },
      rewarded: { cls: 'status-approved', label: 'معتمدة' },
      rejected: { cls: 'status-paused', label: 'مرفوضة' },
    };
    tbody.innerHTML = list.map((r) => {
      const st = statusMap[r.status] || { cls: 'status-pending', label: esc(r.status) };
      return `
      <tr>
        <td class="num">${formatDate(r.created_at)}</td>
        <td><strong>${esc(restName(r.referred_restaurant_id))}</strong></td>
        <td dir="ltr" style="text-align:right"><span class="code-chip">${esc(r.referral_code)}</span></td>
        <td class="num"><strong>${money(r.reward_amount)}</strong></td>
        <td>
          <span class="status-pill ${st.cls}">${st.label}</span>
          ${r.fraud_flags ? `<div class="flag-note">تنبيه تحقق: ${esc(r.fraud_flags)}</div>` : ''}
          ${r.admin_note ? `<div class="muted">${esc(r.admin_note)}</div>` : ''}
        </td>
        <td>
          <div class="actions-cell">
            ${r.status === 'awaiting_review' ? `
              <button class="btn btn-success btn-sm" data-approve-ref="${esc(r.id)}">اعتماد وصرف</button>
              <button class="btn btn-danger-outline btn-sm" data-reject-ref="${esc(r.id)}">رفض</button>
            ` : '<span class="muted">—</span>'}
          </div>
        </td>
      </tr>`;
    }).join('');

    tbody.querySelectorAll('[data-approve-ref]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!confirm('تأكيد اعتماد الدعوة وصرف المكافأة بعد التحقق من الطلب الأول؟')) return;
        btn.disabled = true;
        try {
          const { data, error } = await state.sb.rpc('admin_approve_referral', {
            p_referral_id: btn.dataset.approveRef,
          });
          if (error) throw error;
          toast(`تم اعتماد الدعوة وصرف ${money(data)}`, 'success');
          await loadAllData();
        } catch (e) {
          toast(e.message || 'فشل اعتماد الدعوة', 'error');
          btn.disabled = false;
        }
      });
    });

    tbody.querySelectorAll('[data-reject-ref]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const reason = prompt('سبب رفض مكافأة الدعوة:', 'لم تستوفِ شروط التحقق');
        if (reason === null) return;
        btn.disabled = true;
        try {
          const { error } = await state.sb.rpc('admin_reject_referral', {
            p_referral_id: btn.dataset.rejectRef,
            p_admin_note: reason.trim() || 'مرفوضة بعد المراجعة',
          });
          if (error) throw error;
          toast('تم رفض مكافأة الدعوة', 'success');
          await loadAllData();
        } catch (e) {
          toast(e.message || 'فشل رفض الدعوة', 'error');
          btn.disabled = false;
        }
      });
    });
  }

  function fillSettingsForm() {
    const s = state.settings;
    if (!s) return;
    $('s-commission').value = s.commission_percent ?? 15;
    $('s-min-active').value = s.min_active_balance ?? 20;
    if ($('s-min-delivery-fee')) $('s-min-delivery-fee').value = s.min_delivery_fee ?? 15;
    $('s-min-topup').value = s.min_topup_amount ?? 100;
    $('s-whatsapp').value = s.support_whatsapp || '+212623422858';
    $('s-holder').value = s.bank_account_holder || 'MONSIEUR HAMZA SAADI';
    $('s-bank').value = s.bank_name || 'CIH Bank';
    $('s-account').value = s.bank_account_number || '3684002211024200';
    $('s-swift').value = s.bank_swift || 'CIHMMAMC';
    $('s-rib').value = s.bank_rib || '230 374 3684002211024200 25';
    $('s-iban').value = s.bank_iban || 'MA64 2303 7436 8400 2211 0242 0025';
    if ($('s-referral-reward')) $('s-referral-reward').value = s.referral_reward_amount ?? 25;
    if ($('s-ramadan-enabled')) $('s-ramadan-enabled').value = s.ramadan_mode_enabled === true ? 'true' : 'false';
    if ($('s-ramadan-start')) $('s-ramadan-start').value = s.ramadan_start_date ? String(s.ramadan_start_date).slice(0, 10) : '';
    if ($('s-ramadan-end')) $('s-ramadan-end').value = s.ramadan_end_date ? String(s.ramadan_end_date).slice(0, 10) : '';
  }

  async function approveRequest(id, btn) {
    if (!confirm('تأكيد استلام التحويل البنكي وإضافة المبلغ إلى رصيد المطعم؟')) return;
    btn.disabled = true;
    try {
      const { data, error } = await state.sb.rpc('admin_approve_topup_request', { p_request_id: id });
      if (error) throw error;
      toast(`تم قبول الطلب — الرصيد الجديد: ${money(data)}`, 'success');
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
      toast('تم رفض الطلب وإشعار المطعم', 'success');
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
      toast(`تم تعديل الرصيد — الجديد: ${money(data)}`, 'success');
      await loadAllData();
    } catch (e) {
      toast(e.message || 'فشل تعديل الرصيد', 'error');
    } finally {
      btn.disabled = false;
    }
  }

  function exportCsv() {
    const rows = [
      ['التاريخ', 'المطعم', 'النوع', 'رقم الطلب', 'ثمن الوجبات', 'نسبة العمولة', 'الوصف', 'المبلغ', 'الرصيد بعد الحركة'],
      ...state.transactions.map((t) => [
        formatDate(t.created_at),
        restName(t.restaurant_id),
        t.type,
        t.order_number || '',
        t.order_subtotal ?? '',
        t.commission_rate ?? '',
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
    a.download = `yallaeat-ledger-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    toast('تم تصدير ملف CSV', 'success');
  }

  function bindFilterGroup(selector, key, renderFn) {
    document.querySelectorAll(`${selector} .chip`).forEach((c) => {
      c.addEventListener('click', () => {
        document.querySelectorAll(`${selector} .chip`).forEach((x) => x.classList.remove('active'));
        c.classList.add('active');
        state[key] = c.dataset.filter;
        renderFn();
      });
    });
  }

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
      toast('تم حفظ إعدادات الاتصال', 'success');
    });

    $('login-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      if (!state.sb && !initSupabase()) {
        showLogin('يرجى إدخال إعدادات Supabase أولاً.');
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

    document.querySelectorAll('.nav-item').forEach((item) => {
      item.addEventListener('click', () => {
        document.querySelectorAll('.nav-item').forEach((n) => n.classList.remove('active'));
        document.querySelectorAll('.tab-panel').forEach((p) => p.classList.remove('active'));
        item.classList.add('active');
        state.activeTab = item.dataset.tab;
        $(`tab-${state.activeTab}`).classList.add('active');
        $('page-title').textContent = TAB_TITLES[state.activeTab] || 'لوحة الإدارة';
      });
    });

    bindFilterGroup('#req-filters', 'reqFilter', renderRequests);
    $('req-search').addEventListener('input', renderRequests);
    bindFilterGroup('#rest-filters', 'restFilter', renderRestaurants);
    $('rest-search').addEventListener('input', renderRestaurants);
    bindFilterGroup('#tx-filters', 'txFilter', renderTransactions);
    $('tx-search').addEventListener('input', renderTransactions);
    bindFilterGroup('#cancel-filters', 'cancelFilter', renderCancellations);
    $('cancel-search').addEventListener('input', renderCancellations);
    bindFilterGroup('#report-filters', 'reportFilter', renderReports);
    bindFilterGroup('#payout-filters', 'payoutFilter', renderPayouts);
    $('report-search').addEventListener('input', renderReports);
    bindFilterGroup('#ref-filters', 'refFilter', renderReferrals);
    if ($('ref-search')) $('ref-search').addEventListener('input', renderReferrals);

    $('settings-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const btn = $('save-settings-btn');
      btn.disabled = true;
      try {
        const payload = {
          commission_percent: parseFloat($('s-commission').value),
          min_active_balance: parseFloat($('s-min-active').value),
          min_delivery_fee: Math.max(15, parseFloat($('s-min-delivery-fee')?.value || '15')),
          min_topup_amount: parseFloat($('s-min-topup').value),
          support_whatsapp: $('s-whatsapp').value.trim(),
          bank_account_holder: $('s-holder').value.trim(),
          bank_name: $('s-bank').value.trim(),
          bank_account_number: $('s-account').value.trim(),
          bank_rib: $('s-rib').value.trim(),
          bank_iban: $('s-iban').value.trim(),
          bank_swift: $('s-swift').value.trim(),
          referral_reward_amount: parseFloat($('s-referral-reward')?.value || '25'),
          ramadan_mode_enabled: ($('s-ramadan-enabled')?.value || 'false') === 'true',
          ramadan_start_date: $('s-ramadan-start')?.value ? new Date($('s-ramadan-start').value + 'T00:00:00Z').toISOString() : null,
          ramadan_end_date: $('s-ramadan-end')?.value ? new Date($('s-ramadan-end').value + 'T23:59:59Z').toISOString() : null,
          updated_at: new Date().toISOString(),
        };
        const { error } = await state.sb.from('platform_settings').update(payload).eq('id', 1);
        if (error) throw error;
        toast('تم حفظ الإعدادات بنجاح', 'success');
        await loadAllData();
      } catch (err) {
        toast(err.message || 'فشل حفظ الإعدادات', 'error');
      } finally {
        btn.disabled = false;
      }
    });

    $('confirm-reject-btn').addEventListener('click', confirmReject);
    $('confirm-adjust-btn').addEventListener('click', confirmAdjust);

    $('receipt-zoom-in').addEventListener('click', () => {
      state.receiptZoom = Math.min(3, +(state.receiptZoom + 0.25).toFixed(2));
      applyReceiptTransform();
    });
    $('receipt-zoom-out').addEventListener('click', () => {
      state.receiptZoom = Math.max(0.5, +(state.receiptZoom - 0.25).toFixed(2));
      applyReceiptTransform();
    });
    $('receipt-rotate').addEventListener('click', () => {
      state.receiptRotation = (state.receiptRotation + 90) % 360;
      applyReceiptTransform();
    });
    $('receipt-reset').addEventListener('click', () => {
      state.receiptZoom = 1;
      state.receiptRotation = 0;
      applyReceiptTransform();
    });
    $('receipt-approve-btn').addEventListener('click', async () => {
      if (!state.reviewingRequestId) return;
      await approveRequest(state.reviewingRequestId, $('receipt-approve-btn'));
      $('receipt-modal').classList.add('hidden');
    });
    $('receipt-reject-btn').addEventListener('click', () => {
      if (!state.reviewingRequestId) return;
      const req = state.requests.find((x) => x.id === state.reviewingRequestId);
      if (!req) return;
      $('receipt-modal').classList.add('hidden');
      state.rejectingId = req.id;
      $('reject-modal-info').textContent = `${restName(req.restaurant_id)} — ${money(req.amount)}`;
      $('reject-reason').value = '';
      $('reject-modal').classList.remove('hidden');
    });

    document.querySelectorAll('[data-close]').forEach((el) => {
      el.addEventListener('click', () => {
        $(el.dataset.close)?.classList.add('hidden');
      });
    });
  }

  async function boot() {
    bindEvents();
    if (!initSupabase()) {
      showLogin('يرجى إدخال إعدادات Supabase للبدء.');
      return;
    }
    try {
      const { data } = await state.sb.auth.getSession();
      await ensureAdminSession(data.session);
    } catch (_) {
      showLogin();
    }
  }

  boot();
})();
