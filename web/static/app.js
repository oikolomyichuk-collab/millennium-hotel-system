let currentUser = {
    role: 'Guest',
    clientId: null,
    name: 'Гість'
};

const ROLE_TABS = {
    Guest: [
        { id: 'homePage', label: 'Головна сторінка «Millennium»' },
        { id: 'roomsPage', label: 'Номери готелю' },
        { id: 'authPage', label: 'Авторизація / Реєстрація' }
    ],
    Client: [
        { id: 'homePage', label: 'Головна сторінка «Millennium»' },
        { id: 'roomsPage', label: 'Каталог номерів' },
        { id: 'clientRentPage', label: 'Оренда номера та замовлення додаткових послуг' },
        { id: 'clientInvoicePage', label: 'Мої квитанції та суми' }
    ],
    Manager: [
        { id: 'homePage', label: 'Головна сторінка «Millennium»' },
        { id: 'roomsPage', label: 'Каталог номерів' },
        { id: 'manageBookingsPage', label: 'Поселення, виселення, квитанції' },
        { id: 'manageCatalogPage', label: 'Облік номерів та послуг' },
        { id: 'manageClientsPage', label: 'Клієнти готелю' }
    ],
    Admin: [
        { id: 'homePage', label: 'Головна сторінка «Millennium»' },
        { id: 'roomsPage', label: 'Каталог номерів' },
        { id: 'manageBookingsPage', label: 'Поселення, виселення, квитанції' },
        { id: 'manageCatalogPage', label: 'Облік номерів та послуг' },
        { id: 'manageClientsPage', label: 'Клієнти готелю' },
        { id: 'adminAddManagerPage', label: 'Додавання менеджера' },
        { id: 'adminSystemPage', label: 'База даних: клієнти, послуги та аудит' }
    ]
};

function getNormalizedRole(role) {
    if (!role) return 'Guest';
    const clean = String(role).trim().toLowerCase();
    if (clean === 'client') return 'Client';
    if (clean === 'manager') return 'Manager';
    if (clean === 'admin') return 'Admin';
    return 'Guest';
}

function toggleSidebar() {
    renderSidebar();
    document.getElementById('sidebar').classList.toggle('open');
    document.getElementById('overlay').classList.toggle('show');
}

function closeSidebar() {
    document.getElementById('sidebar').classList.remove('open');
    document.getElementById('overlay').classList.remove('show');
}

function showAlert(msg, isError = false) {
    const box = document.getElementById('alertBox');
    box.textContent = msg;
    box.className = 'alert ' + (isError ? 'alert-error' : 'alert-ok');
    box.style.display = 'block';
    setTimeout(() => {
        box.style.display = 'none';
    }, 6000);
}

function renderSidebar() {
    const nav = document.getElementById('sidebarMenu');
    if (!nav) return;

    const roleKey = getNormalizedRole(currentUser.role);
    currentUser.role = roleKey;

    const tabs = ROLE_TABS[roleKey] || ROLE_TABS.Guest;
    nav.innerHTML = '';

    tabs.forEach(tab => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'sidebar-link';
        btn.textContent = tab.label;
        btn.onclick = () => {
            showPage(tab.id);
            closeSidebar();
        };
        nav.appendChild(btn);
    });
}

function updateTopbar() {
    const status = document.getElementById('userStatusText');
    const authBtn = document.getElementById('authTopBtn');
    const logoutBtn = document.getElementById('logoutTopBtn');
    const heroLoginBtn = document.getElementById('heroLoginBtn');
    const heroRentBtn = document.getElementById('heroRentBtn');
    const heroInvoicesBtn = document.getElementById('heroInvoicesBtn');

    const roleKey = getNormalizedRole(currentUser.role);
    currentUser.role = roleKey;

    if (roleKey === 'Guest') {
        status.textContent = 'Роль: Гість';
        authBtn.style.display = 'inline-block';
        logoutBtn.style.display = 'none';
        heroLoginBtn.style.display = 'inline-block';
        heroRentBtn.style.display = 'none';
        heroInvoicesBtn.style.display = 'none';
    } else {
        status.textContent = `${currentUser.name} (${roleKey})`;
        authBtn.style.display = 'none';
        logoutBtn.style.display = 'inline-block';
        heroLoginBtn.style.display = 'none';

        if (roleKey === 'Client') {
            heroRentBtn.style.display = 'inline-block';
            heroInvoicesBtn.style.display = 'inline-block';
        } else {
            heroRentBtn.style.display = 'none';
            heroInvoicesBtn.style.display = 'none';
        }
    }
    renderSidebar();
}

function showPage(pageId) {
    document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
    const target = document.getElementById(pageId);
    if (target) target.classList.add('active');

    if (pageId === 'roomsPage') loadRooms();
    if (pageId === 'clientRentPage') loadClientRentData();
    if (pageId === 'clientInvoicePage') loadClientInvoices();
    if (pageId === 'manageBookingsPage') loadManagerBookings();
    if (pageId === 'manageCatalogPage') loadManagerCatalog();
    if (pageId === 'manageClientsPage') loadManagerClients();
    if (pageId === 'adminAddManagerPage') loadManagersList();
    if (pageId === 'adminSystemPage') loadAdminSystem();
}

async function submitLogin() {
    const login = document.getElementById('loginInput').value;
    const password = document.getElementById('passwordInput').value;

    const res = await fetch('/api/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ login, password })
    });
    const json = await res.json();

    if (json.status !== 'ok') {
        return showAlert(json.message, true);
    }

    currentUser = {
        role: getNormalizedRole(json.role),
        clientId: json.client_id,
        name: json.name
    };

    document.getElementById('loginInput').value = '';
    document.getElementById('passwordInput').value = '';

    updateTopbar();
    closeSidebar();
    showPage('homePage');
    showAlert(json.message);
}

async function submitRegister() {
    const payload = {
        login: document.getElementById('regLogin').value,
        password: document.getElementById('regPassword').value,
        email: document.getElementById('regEmail').value,
        phone: document.getElementById('regPhone').value,
        full_name: document.getElementById('regFullName').value,
        passport: document.getElementById('regPassport').value
    };

    const res = await fetch('/api/register', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();

    if (json.status !== 'ok') {
        return showAlert(json.message, true);
    }

    currentUser = {
        role: getNormalizedRole(json.role),
        clientId: json.client_id,
        name: json.name
    };

    updateTopbar();
    closeSidebar();
    showPage('homePage');
    showAlert(json.message);
}

function logoutUser() {
    currentUser = { role: 'Guest', clientId: null, name: 'Гість' };
    updateTopbar();
    closeSidebar();
    showPage('homePage');
    showAlert('Ви вийшли з облікового запису');
}

async function loadRooms() {
    const res = await fetch(`/api/rooms?role=${currentUser.role}`);
    const json = await res.json();
    if (json.status !== 'ok') return showAlert(json.message, true);

    const isGuest = currentUser.role === 'Guest';
    document.getElementById('guestLockLabel').style.display = isGuest ? 'inline-block' : 'none';

    const tbody = document.getElementById('roomsTableBody');
    tbody.innerHTML = '';

    json.data.forEach(room => {
        const isFree = room.Status === 'Вільний';
        let actionHtml = '';

        if (isGuest) {
            actionHtml = `<button class="btn btn-sm" disabled>Заблоковано</button>`;
        } else if (isFree && currentUser.role === 'Client') {
            actionHtml = `<button class="btn btn-sm btn-green" onclick="quickSelectRoom(${room.Id})">Орендувати та замовити послуги</button>`;
        } else if (isFree) {
            actionHtml = `<span class="status-free">Доступний</span>`;
        } else {
            actionHtml = `<span class="status-rented">Зайнятий</span>`;
        }

        tbody.innerHTML += `
            <tr>
                <td><strong>${room.RoomNumber}</strong></td>
                <td>${room.Floor} поверх</td>
                <td>${room.Category}</td>
                <td>${room.Capacity} осіб</td>
                <td>${room.BasePrice} грн</td>
                <td><span class="${isFree ? 'status-free' : 'status-rented'}">${room.Status}</span></td>
                <td>${actionHtml}</td>
            </tr>`;
    });
}

function quickSelectRoom(roomId) {
    showPage('clientRentPage');
    setTimeout(() => {
        document.getElementById('clientRoomSelect').value = roomId;
    }, 200);
}

async function loadClientRentData() {
    const [roomsRes, srvRes, bookRes] = await Promise.all([
        fetch(`/api/rooms?role=${currentUser.role}`),
        fetch(`/api/services?role=${currentUser.role}`),
        fetch(`/api/bookings?role=Client&client_id=${currentUser.clientId}`)
    ]);

    const roomsJson = await roomsRes.json();
    const srvJson = await srvRes.json();
    const bookJson = await bookRes.json();

    const roomSel = document.getElementById('clientRoomSelect');
    roomSel.innerHTML = '';
    if (roomsJson.status === 'ok') {
        roomsJson.data.filter(r => r.Status === 'Вільний').forEach(r => {
            roomSel.innerHTML += `<option value="${r.Id}">Кімната №${r.RoomNumber} — ${r.Category} (${r.BasePrice} грн/доба)</option>`;
        });
    }

    const srvSel = document.getElementById('clientServiceSelect');
    srvSel.innerHTML = '';
    if (srvJson.status === 'ok') {
        srvJson.data.forEach(s => {
            srvSel.innerHTML += `<option value="${s.Id}">${s.Name} (${s.Price} грн)</option>`;
        });
    }

    const bookSel = document.getElementById('clientBookingSelect');
    bookSel.innerHTML = '';
    if (bookJson.status === 'ok') {
        bookJson.data.forEach(b => {
            bookSel.innerHTML += `<option value="${b.Id}">Бронювання №${b.Id} — Кімната ${b.RoomNumber} (${b.Status})</option>`;
        });
    }
}

async function submitClientRent() {
    const payload = {
        role: currentUser.role,
        client_id: currentUser.clientId,
        room_id: document.getElementById('clientRoomSelect').value,
        check_in: document.getElementById('clientCheckIn').value.replace('T', ' ') + ':00',
        check_out: document.getElementById('clientCheckOut').value.replace('T', ' ') + ':00'
    };

    const res = await fetch('/api/book', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') loadClientRentData();
}

async function submitClientService() {
    const payload = {
        role: currentUser.role,
        booking_id: document.getElementById('clientBookingSelect').value,
        service_id: document.getElementById('clientServiceSelect').value,
        quantity: document.getElementById('clientServiceQty').value
    };

    const res = await fetch('/api/add-service', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
}

function getPaymentStatusHtml(b) {
    if (b.IsPaid) {
        return '<span class="status-free">Повністю оплачено</span>';
    }
    if (b.Status === 'Заселено') {
        return '<span class="status-free">Номер оплачено</span><br><small>Доп. послуги при здачі ключів</small>';
    }
    return '<span class="status-rented">Очікує оплати при заселенні</span>';
}

async function loadClientInvoices() {
    const res = await fetch(`/api/bookings?role=Client&client_id=${currentUser.clientId}`);
    const json = await res.json();
    if (json.status !== 'ok') return showAlert(json.message, true);

    const tbody = document.getElementById('clientInvoicesBody');
    tbody.innerHTML = '';

    json.data.forEach(b => {
        tbody.innerHTML += `
            <tr>
                <td>${b.Id}</td>
                <td><strong>${b.RoomNumber}</strong></td>
                <td>${b.CheckInDate}</td>
                <td>${b.CheckOutDate}</td>
                <td>${b.Status}</td>
                <td>${b.RoomCharge.toFixed(2)} грн</td>
                <td>${b.ServiceCharge.toFixed(2)} грн</td>
                <td><strong>${b.TotalAmount.toFixed(2)} грн</strong></td>
                <td>${getPaymentStatusHtml(b)}</td>
            </tr>`;
    });
}

function toggleStaffCreateUserForm() {
    const block = document.getElementById('staffCreateUserBlock');
    if (!block) return;
    block.style.display = block.style.display === 'none' ? 'block' : 'none';
}

async function submitManagerNewClient() {
    const payload = {
        role: currentUser.role,
        full_name: document.getElementById('mgrNewClientName').value,
        phone: document.getElementById('mgrNewClientPhone').value,
        passport: document.getElementById('mgrNewClientPassport').value,
        email: document.getElementById('mgrNewClientEmail').value,
        login: document.getElementById('mgrNewClientLogin').value,
        password: document.getElementById('mgrNewClientPassword').value
    };

    const res = await fetch('/api/manager/add-client', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');

    if (json.status === 'ok') {
        document.getElementById('mgrNewClientName').value = '';
        document.getElementById('mgrNewClientPhone').value = '';
        document.getElementById('mgrNewClientPassport').value = '';
        document.getElementById('mgrNewClientEmail').value = '';
        document.getElementById('mgrNewClientLogin').value = '';
        document.getElementById('mgrNewClientPassword').value = '';
        toggleStaffCreateUserForm();
        await loadManagerBookings();
        if (json.client_id) {
            document.getElementById('mgrClientSelect').value = json.client_id;
        }
    }
}

async function loadManagerBookings() {
    const [bookRes, roomsRes, clientsRes] = await Promise.all([
        fetch(`/api/bookings?role=${currentUser.role}`),
        fetch(`/api/rooms?role=${currentUser.role}`),
        fetch(`/api/clients?role=${currentUser.role}`)
    ]);

    const bookJson = await bookRes.json();
    const roomsJson = await roomsRes.json();
    const clientsJson = await clientsRes.json();

    if (clientsJson.status === 'ok') {
        const cSel = document.getElementById('mgrClientSelect');
        cSel.innerHTML = '';
        clientsJson.data.forEach(c => {
            cSel.innerHTML += `<option value="${c.Id}">${c.FullName} (Паспорт у БД: ${c.PassportData})</option>`;
        });
    }

    if (roomsJson.status === 'ok') {
        const rSel = document.getElementById('mgrRoomSelect');
        rSel.innerHTML = '';
        roomsJson.data.filter(r => r.Status === 'Вільний').forEach(r => {
            rSel.innerHTML += `<option value="${r.Id}">Кімната №${r.RoomNumber} (${r.Category})</option>`;
        });
    }

    if (bookJson.status !== 'ok') return showAlert(bookJson.message, true);

    document.getElementById('totalRevenueLabel').textContent = `Виручка: ${bookJson.revenue.toFixed(2)} грн`;
    const tbody = document.getElementById('mgrBookingsBody');
    tbody.innerHTML = '';

    bookJson.data.forEach(b => {
        let actionBtn = '';
        if (b.Status === 'Заброньовано') {
            actionBtn = `<button class="btn btn-sm btn-green" onclick="managerCheckIn(${b.Id})">Заселити (оплата номера)</button>`;
        } else if (b.Status === 'Заселено') {
            actionBtn = `<button class="btn btn-sm btn-red" onclick="managerCheckOut(${b.Id})">Виселити (здача ключів)</button>`;
        }

        tbody.innerHTML += `
            <tr>
                <td>${b.Id}</td>
                <td>${b.FullName}<br><small>Паспорт: ${b.PassportData}</small></td>
                <td><strong>${b.RoomNumber}</strong></td>
                <td>${b.CheckInDate}<br>${b.CheckOutDate}</td>
                <td>${b.Status}</td>
                <td>${b.RoomCharge.toFixed(2)} грн</td>
                <td>${b.ServiceCharge.toFixed(2)} грн</td>
                <td><strong>${b.TotalAmount.toFixed(2)} грн</strong></td>
                <td>${getPaymentStatusHtml(b)}</td>
                <td>${actionBtn}</td>
            </tr>`;
    });
}

async function submitManagerBooking() {
    const payload = {
        role: currentUser.role,
        client_id: document.getElementById('mgrClientSelect').value,
        room_id: document.getElementById('mgrRoomSelect').value,
        check_in: document.getElementById('mgrCheckIn').value.replace('T', ' ') + ':00',
        check_out: document.getElementById('mgrCheckOut').value.replace('T', ' ') + ':00'
    };

    const res = await fetch('/api/book', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') loadManagerBookings();
}

async function managerCheckIn(bookingId) {
    const res = await fetch(`/api/checkin/${bookingId}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ role: currentUser.role })
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') {
        loadManagerBookings();
    }
}

async function managerCheckOut(bookingId) {
    const res = await fetch(`/api/checkout/${bookingId}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ role: currentUser.role })
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') loadManagerBookings();
}

async function loadManagerCatalog() {
    const [catRes, srvRes] = await Promise.all([
        fetch(`/api/categories?role=${currentUser.role}`),
        fetch(`/api/services?role=${currentUser.role}`)
    ]);

    const catJson = await catRes.json();
    const srvJson = await srvRes.json();

    if (catJson.status === 'ok') {
        const catSel = document.getElementById('newRoomCategory');
        catSel.innerHTML = '';
        catJson.data.forEach(c => {
            catSel.innerHTML += `<option value="${c.Id}">${c.Description} (${c.BasePrice} грн)</option>`;
        });
    }

    if (srvJson.status === 'ok') {
        const tbody = document.getElementById('mgrServicesBody');
        tbody.innerHTML = '';
        srvJson.data.forEach(s => {
            tbody.innerHTML += `
                <tr>
                    <td>${s.Id}</td>
                    <td><strong>${s.Name}</strong></td>
                    <td>${s.Description}</td>
                    <td>${s.Price} грн</td>
                </tr>`;
        });
    }
}

async function submitNewRoom() {
    const payload = {
        role: currentUser.role,
        room_number: document.getElementById('newRoomNumber').value,
        category_id: document.getElementById('newRoomCategory').value,
        floor: document.getElementById('newRoomFloor').value
    };

    const res = await fetch('/api/rooms', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
}

async function submitNewService() {
    const payload = {
        role: currentUser.role,
        name: document.getElementById('newSrvName').value,
        description: document.getElementById('newSrvDesc').value,
        price: document.getElementById('newSrvPrice').value
    };

    const res = await fetch('/api/services', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') loadManagerCatalog();
}

async function loadManagerClients() {
    const res = await fetch(`/api/clients?role=${currentUser.role}`);
    const json = await res.json();
    if (json.status !== 'ok') return showAlert(json.message, true);

    const tbody = document.getElementById('mgrClientsBody');
    tbody.innerHTML = '';
    json.data.forEach(c => {
        tbody.innerHTML += `
            <tr>
                <td>${c.Id}</td>
                <td><strong>${c.FullName}</strong></td>
                <td>${c.Phone}</td>
                <td>${c.PassportData}</td>
                <td>${c.Email}</td>
            </tr>`;
    });
}

async function submitNewManager() {
    const payload = {
        role: currentUser.role,
        name: document.getElementById('newMgrName').value,
        login: document.getElementById('newMgrLogin').value,
        password: document.getElementById('newMgrPassword').value
    };

    const res = await fetch('/api/add-manager', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
    });
    const json = await res.json();
    showAlert(json.message, json.status !== 'ok');
    if (json.status === 'ok') {
        document.getElementById('newMgrName').value = '';
        document.getElementById('newMgrLogin').value = '';
        document.getElementById('newMgrPassword').value = '';
        loadManagersList();
    }
}

async function loadManagersList() {
    const res = await fetch(`/api/users?role=${currentUser.role}`);
    const json = await res.json();
    if (json.status !== 'ok') return;

    const tbody = document.getElementById('managersListBody');
    tbody.innerHTML = '';
    json.data.filter(u => u.role === 'Manager').forEach(m => {
        tbody.innerHTML += `
            <tr>
                <td><strong>${m.login}</strong></td>
                <td>${m.name}</td>
                <td>${m.role}</td>
            </tr>`;
    });
}

async function loadAdminSystem() {
    const [clientsRes, servicesRes, usersRes, logsRes] = await Promise.all([
        fetch(`/api/clients?role=${currentUser.role}`),
        fetch(`/api/services?role=${currentUser.role}`),
        fetch(`/api/users?role=${currentUser.role}`),
        fetch(`/api/logs?role=${currentUser.role}`)
    ]);

    const clientsJson = await clientsRes.json();
    const servicesJson = await servicesRes.json();
    const usersJson = await usersRes.json();
    const logsJson = await logsRes.json();

    if (clientsJson.status === 'ok') {
        const cBody = document.getElementById('adminClientsDbBody');
        cBody.innerHTML = '';
        clientsJson.data.forEach(c => {
            cBody.innerHTML += `
                <tr>
                    <td>${c.Id}</td>
                    <td><strong>${c.FullName}</strong></td>
                    <td>${c.Phone}</td>
                    <td>${c.PassportData}</td>
                    <td>${c.Email}</td>
                </tr>`;
        });
    }

    if (servicesJson.status === 'ok') {
        const sBody = document.getElementById('adminServicesDbBody');
        sBody.innerHTML = '';
        servicesJson.data.forEach(s => {
            sBody.innerHTML += `
                <tr>
                    <td>${s.Id}</td>
                    <td><strong>${s.Name}</strong></td>
                    <td>${s.Description}</td>
                    <td>${s.Price} грн</td>
                </tr>`;
        });
    }

    if (usersJson.status === 'ok') {
        const uBody = document.getElementById('adminUsersBody');
        uBody.innerHTML = '';
        usersJson.data.forEach(u => {
            uBody.innerHTML += `
                <tr>
                    <td><strong>${u.login}</strong></td>
                    <td>${u.name}</td>
                    <td>${u.role}</td>
                    <td>${u.client_id ?? '—'}</td>
                </tr>`;
        });
    }

    if (logsJson.status === 'ok') {
        const lBody = document.getElementById('adminLogsBody');
        lBody.innerHTML = '';
        logsJson.data.forEach(l => {
            lBody.innerHTML += `
                <tr>
                    <td>${l.LogId}</td>
                    <td><strong>${l.TableName}</strong></td>
                    <td>${l.RecordId}</td>
                    <td>${l.ActionType}</td>
                    <td>${l.ChangeDetails}</td>
                    <td>${l.ModifiedTime}</td>
                </tr>`;
        });
    }
}

updateTopbar();