// Данные для билетов
const allTickets = [
    { id: "TXN-7891", name: "Иванов А.П.", route: "Москва - СПб", date: "22.12.2025", price: "2,500 ₽", status: "paid" },
    { id: "TXN-7890", name: "Петрова М.С.", route: "Казань - Уфа", date: "22.12.2025", price: "1,800 ₽", status: "paid" },
    { id: "TXN-7889", name: "Сидоров В.К.", route: "Новосибирск - Омск", date: "22.12.2025", price: "1,200 ₽", status: "pending" },
    { id: "TXN-7888", name: "Козлова Е.А.", route: "Екатеринбург - Челябинск", date: "21.12.2025", price: "900 ₽", status: "cancelled" },
    { id: "TXN-7887", name: "Николаев Д.И.", route: "Сочи - Краснодар", date: "21.12.2025", price: "1,500 ₽", status: "paid" },
    { id: "TXN-7886", name: "Смирнова А.В.", route: "Москва - СПб", date: "20.12.2025", price: "2,500 ₽", status: "paid" },
    { id: "TXN-7885", name: "Федоров П.К.", route: "Казань - Уфа", date: "20.12.2025", price: "1,800 ₽", status: "paid" },
    { id: "TXN-7884", name: "Волкова О.Н.", route: "Новосибирск - Омск", date: "19.12.2025", price: "1,200 ₽", status: "cancelled" }
];

// Функция переключения разделов
function showSection(sectionId) {
    console.log('Переключение на раздел:', sectionId);
    
    // Скрываем все секции
    document.querySelectorAll('.section').forEach(section => {
        section.classList.remove('active-section');
    });
    
    // Показываем выбранную секцию
    document.getElementById(sectionId + '-section').classList.add('active-section');
    
    // Обновляем активную кнопку в навигации
    document.querySelectorAll('nav a').forEach(link => {
        link.classList.remove('active');
    });
    event.target.classList.add('active');
    
    // Если открыли раздел с билетами, заполняем таблицу
    if (sectionId === 'tickets') {
        populateAllTickets();
    }
    
    showMessage(`Открыт раздел: ${sectionId === 'stats' ? 'Статистика' : sectionId === 'routes' ? 'Маршруты' : 'Билеты'}`);
}

// Заполнение таблицы всех билетов
function populateAllTickets() {
    const tableBody = document.getElementById('all-tickets-table');
    tableBody.innerHTML = '';
    
    allTickets.forEach(ticket => {
        const row = document.createElement('tr');
        
        let statusClass = 'status-paid';
        let statusText = 'Оплачено';
        
        if (ticket.status === 'pending') {
            statusClass = 'status-pending';
            statusText = 'В обработке';
        } else if (ticket.status === 'cancelled') {
            statusClass = 'status-cancelled';
            statusText = 'Отменено';
        }
        
        row.innerHTML = `
            <td><code>${ticket.id}</code></td>
            <td>${ticket.name}</td>
            <td>${ticket.route}</td>
            <td>${ticket.date}</td>
            <td><strong>${ticket.price}</strong></td>
            <td><span class="status ${statusClass}">${statusText}</span></td>
        `;
        
        tableBody.appendChild(row);
    });
}

// Функция обновления данных
function updateData() {
    console.log('Обновление данных...');
    
    // Обновляем статистику
    const ticketsSold = document.getElementById('tickets-sold');
    const revenue = document.getElementById('revenue');
    const routesCount = document.getElementById('routes-count');
    
    // Генерируем случайные изменения
    const newTickets = 1248 + Math.floor(Math.random() * 50);
    const newRevenue = 254300 + Math.floor(Math.random() * 5000);
    const newRoutes = 24 + Math.floor(Math.random() * 3);
    
    // Обновляем числа
    ticketsSold.textContent = newTickets.toLocaleString();
    revenue.textContent = newRevenue.toLocaleString('ru-RU') + ' ₽';
    routesCount.textContent = newRoutes;
    
    // Добавляем новый билет в таблицу
    addNewTicket();
    
    // Обновляем таблицу всех билетов если она видна
    if (document.getElementById('tickets-section').classList.contains('active-section')) {
        populateAllTickets();
    }
    
    showMessage('Данные успешно обновлены!');
}

// Добавление нового билета в таблицу
function addNewTicket() {
    const tableBody = document.getElementById('tickets-table');
    const newRow = document.createElement('tr');
    
    // Генерируем случайные данные
    const ticketId = 'TXN-' + (7892 + Math.floor(Math.random() * 100));
    const names = ['Петров И.С.', 'Смирнова А.В.', 'Кузнецов Д.П.', 'Васильева Е.К.'];
    const amounts = ['1,500 ₽', '2,300 ₽', '900 ₽', '1,800 ₽'];
    
    const randomName = names[Math.floor(Math.random() * names.length)];
    const randomAmount = amounts[Math.floor(Math.random() * amounts.length)];
    
    newRow.innerHTML = `
        <td>${ticketId}</td>
        <td>${randomName}</td>
        <td>${randomAmount}</td>
    `;
    
    // Добавляем в начало таблицы
    tableBody.insertBefore(newRow, tableBody.firstChild);
    
    // Ограничиваем количество строк (максимум 10)
    if (tableBody.children.length > 10) {
        tableBody.removeChild(tableBody.lastChild);
    }
}

// Показать сообщение
function showMessage(text) {
    // Удаляем старое сообщение если есть
    const oldMessage = document.querySelector('.notification');
    if (oldMessage) oldMessage.remove();
    
    // Создаем элемент сообщения
    const message = document.createElement('div');
    message.className = 'notification';
    message.textContent = text;
    message.style.cssText = `
        position: fixed;
        top: 20px;
        right: 20px;
        background: #2ecc71;
        color: white;
        padding: 15px 25px;
        border-radius: 8px;
        box-shadow: 0 5px 15px rgba(0,0,0,0.2);
        z-index: 1000;
        animation: slideIn 0.3s ease;
    `;
    
    document.body.appendChild(message);
    
    // Удаляем через 3 секунды
    setTimeout(() => {
        message.style.animation = 'slideOut 0.3s ease';
        setTimeout(() => {
            message.remove();
        }, 300);
    }, 3000);
}

// Добавляем стили для анимации
const style = document.createElement('style');
style.textContent = `
    @keyframes slideIn {
        from { transform: translateX(100%); opacity: 0; }
        to { transform: translateX(0); opacity: 1; }
    }
    @keyframes slideOut {
        from { transform: translateX(0); opacity: 1; }
        to { transform: translateX(100%); opacity: 0; }
    }
`;
document.head.appendChild(style);

// Инициализация при загрузке страницы
document.addEventListener('DOMContentLoaded', function() {
    console.log('Страница загружена');
    
    // Заполняем таблицу всех билетов
    populateAllTickets();
    
    // Добавляем текущую дату
    const today = new Date();
    const dateElement = document.createElement('div');
    dateElement.style.cssText = `
        text-align: center;
        color: #7f8c8d;
        margin: 10px 0 30px 0;
        font-size: 14px;
    `;
    dateElement.textContent = 'Дата: ' + today.toLocaleDateString('ru-RU');
    
    const mainElement = document.querySelector('main');
    mainElement.insertBefore(dateElement, mainElement.querySelector('.section'));
    
    // Добавляем обработчики фильтров для билетов
    const searchInput = document.getElementById('search-tickets');
    const statusFilter = document.getElementById('status-filter');
    
    if (searchInput) {
        searchInput.addEventListener('input', filterTickets);
    }
    
    if (statusFilter) {
        statusFilter.addEventListener('change', filterTickets);
    }
    
    // По умолчанию показываем раздел статистики
    showSection('stats');
});

// Функция фильтрации билетов
function filterTickets() {
    const searchTerm = document.getElementById('search-tickets').value.toLowerCase();
    const statusFilter = document.getElementById('status-filter').value;
    
    const rows = document.querySelectorAll('#all-tickets-table tr');
    
    rows.forEach(row => {
        const name = row.cells[1]?.textContent.toLowerCase() || '';
        const id = row.cells[0]?.textContent.toLowerCase() || '';
        const status = row.cells[5]?.textContent.toLowerCase() || '';
        
        let matchesSearch = name.includes(searchTerm) || id.includes(searchTerm);
        let matchesStatus = statusFilter === 'all' || 
                           (statusFilter === 'paid' && status.includes('оплачено')) ||
                           (statusFilter === 'pending' && status.includes('обработке')) ||
                           (statusFilter === 'cancelled' && status.includes('отменено'));
        
        row.style.display = (matchesSearch && matchesStatus) ? '' : 'none';
    });
}
