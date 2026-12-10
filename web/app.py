from flask import Flask, render_template, request, jsonify
import mysql.connector
from mysql.connector import Error
import hashlib
import json
import os

app = Flask(__name__)

USERS_FILE = 'users.json'

DB_CONFIG = {
    'host': 'localhost',
    'database': 'hotel',
    'charset': 'utf8mb4'
}

DB_CREDENTIALS = {
    'Guest': {'user': 'Guest', 'password': '1111'},
    'Client': {'user': 'Client', 'password': '1112'},
    'Manager': {'user': 'Manager', 'password': '1113'},
    'Admin': {'user': 'Admin', 'password': '1114'}
}


def hash_password(password):
    return hashlib.sha256(password.encode('utf-8')).hexdigest()


def init_users_storage():
    if not os.path.exists(USERS_FILE):
        default_users = {
            "admin": {
                "password": hash_password("1114"),
                "role": "Admin",
                "client_id": None,
                "name": "Адміністратор системи"
            },
            "manager": {
                "password": hash_password("1113"),
                "role": "Manager",
                "client_id": None,
                "name": "Менеджер рецепції"
            },
            "client": {
                "password": hash_password("1112"),
                "role": "Client",
                "client_id": 1,
                "name": "Захаренко Дмитро Іванович"
            },
            "zakharenko": {
                "password": hash_password("1112"),
                "role": "Client",
                "client_id": 1,
                "name": "Захаренко Дмитро Іванович"
            },
            "kovalenko": {
                "password": hash_password("1112"),
                "role": "Client",
                "client_id": 2,
                "name": "Коваленко Олена Петрівна"
            }
        }
        with open(USERS_FILE, 'w', encoding='utf-8') as f:
            json.dump(default_users, f, ensure_ascii=False, indent=4)


def load_users():
    init_users_storage()
    with open(USERS_FILE, 'r', encoding='utf-8') as f:
        return json.load(f)


def save_users(users):
    with open(USERS_FILE, 'w', encoding='utf-8') as f:
        json.dump(users, f, ensure_ascii=False, indent=4)


def get_db_connection(role='Guest'):
    creds = DB_CREDENTIALS.get(role, DB_CREDENTIALS['Guest'])
    return mysql.connector.connect(
        host=DB_CONFIG['host'],
        database=DB_CONFIG['database'],
        user=creds['user'],
        password=creds['password'],
        charset=DB_CONFIG['charset']
    )


@app.route('/')
def index():
    return render_template('index.html')


@app.route('/api/login', methods=['POST'])
def login():
    data = request.json
    login_name = data.get('login', '').strip().lower()
    password = data.get('password', '').strip()

    users = load_users()
    user = users.get(login_name)

    if not user or user['password'] != hash_password(password):
        return jsonify({'status': 'error', 'message': 'Невірний логін або пароль'})

    return jsonify({
        'status': 'ok',
        'login': login_name,
        'role': user['role'],
        'client_id': user['client_id'],
        'name': user['name'],
        'message': f"Вхід виконано: {user['name']} ({user['role']})"
    })


@app.route('/api/register', methods=['POST'])
def register_client():
    data = request.json
    login_name = data.get('login', '').strip().lower()
    password = data.get('password', '').strip()
    phone = data.get('phone', '').strip()
    full_name = data.get('full_name', '').strip()
    passport = data.get('passport', '').strip()
    email = data.get('email', '').strip()

    if not all([login_name, password, phone, full_name, passport, email]):
        return jsonify({'status': 'error', 'message': 'Заповніть усі поля, включаючи електронну пошту'})

    users = load_users()
    if login_name in users:
        return jsonify({'status': 'error', 'message': 'Користувач із таким логіном вже існує'})

    try:
        conn = get_db_connection('Manager')
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO Client (FullName, Phone, PassportData, Email) VALUES (%s, %s, %s, %s)",
            (full_name, phone, passport, email)
        )
        conn.commit()
        new_client_id = cursor.lastrowid
        cursor.close()
        conn.close()

        users[login_name] = {
            "password": hash_password(password),
            "role": "Client",
            "client_id": new_client_id,
            "name": full_name
        }
        save_users(users)

        return jsonify({
            'status': 'ok',
            'login': login_name,
            'role': 'Client',
            'client_id': new_client_id,
            'name': full_name,
            'message': 'Реєстрація успішна! Ви увійшли як Клієнт.'
        })
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/manager/add-client', methods=['POST'])
def manager_add_client():
    data = request.json
    role = data.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})

    full_name = data.get('full_name', '').strip()
    phone = data.get('phone', '').strip()
    passport = data.get('passport', '').strip()
    email = data.get('email', '').strip()
    login_name = data.get('login', '').strip().lower()
    password = data.get('password', '').strip()

    if not full_name or not phone or not passport or not email:
        return jsonify({'status': 'error', 'message': 'Заповніть ПІБ, телефон, паспортні дані та email нового користувача'})

    users = load_users()
    if login_name and login_name in users:
        return jsonify({'status': 'error', 'message': 'Користувач із таким логіном вже існує'})

    try:
        conn = get_db_connection(role)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO Client (FullName, Phone, PassportData, Email) VALUES (%s, %s, %s, %s)",
            (full_name, phone, passport, email)
        )
        conn.commit()
        new_id = cursor.lastrowid
        cursor.close()
        conn.close()

        if login_name and password:
            users[login_name] = {
                "password": hash_password(password),
                "role": "Client",
                "client_id": new_id,
                "name": full_name
            }
            save_users(users)

        return jsonify({
            'status': 'ok',
            'client_id': new_id,
            'message': f'Нового користувача «{full_name}» (паспорт: {passport}, email: {email}) додано до бази даних!'
        })
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/add-manager', methods=['POST'])
def add_manager():
    data = request.json
    if data.get('role') != 'Admin':
        return jsonify({'status': 'error', 'message': 'Тільки Адміністратор може додавати менеджерів'})

    login_name = data.get('login', '').strip().lower()
    password = data.get('password', '').strip()
    name = data.get('name', '').strip()

    if not all([login_name, password, name]):
        return jsonify({'status': 'error', 'message': 'Вкажіть ПІБ, логін та пароль менеджера'})

    users = load_users()
    if login_name in users:
        return jsonify({'status': 'error', 'message': 'Цей логін уже зайнятий'})

    users[login_name] = {
        "password": hash_password(password),
        "role": "Manager",
        "client_id": None,
        "name": name
    }
    save_users(users)
    return jsonify({'status': 'ok', 'message': f'Менеджера {name} успішно створено'})


@app.route('/api/users', methods=['GET'])
def get_all_users():
    role = request.args.get('role', 'Guest')
    if role != 'Admin':
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})

    users = load_users()
    result = []
    for k, v in users.items():
        result.append({
            'login': k,
            'name': v['name'],
            'role': v['role'],
            'client_id': v['client_id']
        })
    return jsonify({'status': 'ok', 'data': result})


@app.route('/api/rooms', methods=['GET'])
def get_rooms():
    role = request.args.get('role', 'Guest')
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT Room.Id, Room.RoomNumber, Room.Floor, Room.Status,
                   RoomCategory.Description AS Category, RoomCategory.Capacity, RoomCategory.BasePrice
            FROM Room
            JOIN RoomCategory ON Room.CategoryId = RoomCategory.Id
            ORDER BY Room.RoomNumber
        """)
        rows = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/rooms', methods=['POST'])
def add_room():
    data = request.json
    role = data.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO Room (CategoryId, RoomNumber, Status, Floor) VALUES (%s, %s, 'Вільний', %s)",
            (data['category_id'], data['room_number'], data['floor'])
        )
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'message': f"Номер {data['room_number']} додано до бази даних"})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/categories', methods=['GET'])
def get_categories():
    role = request.args.get('role', 'Guest')
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM RoomCategory")
        rows = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/clients', methods=['GET'])
def get_clients():
    role = request.args.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Недостатньо прав'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM Client ORDER BY Id DESC")
        rows = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/services', methods=['GET'])
def get_services():
    role = request.args.get('role', 'Guest')
    db_role = 'Manager' if role == 'Client' else role
    try:
        conn = get_db_connection(db_role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM Service ORDER BY Id ASC")
        rows = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/services', methods=['POST'])
def add_service():
    data = request.json
    role = data.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO Service (Name, Description, Price) VALUES (%s, %s, %s)",
            (data['name'], data['description'], data['price'])
        )
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'message': f"Послугу «{data['name']}» додано до бази даних"})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/bookings', methods=['GET'])
def get_bookings():
    role = request.args.get('role', 'Guest')
    client_id = request.args.get('client_id')
    if role == 'Guest':
        return jsonify({'status': 'error', 'message': 'Авторизуйтеся у системі'})

    db_role = 'Manager' if role == 'Client' else role
    try:
        conn = get_db_connection(db_role)
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT Booking.Id, Booking.CheckInDate, Booking.CheckOutDate, Booking.Status,
                   Client.Id AS ClientId, Client.FullName, Client.PassportData,
                   Room.RoomNumber,
                   IFNULL(Invoice.RoomCharge, 0) AS RoomCharge,
                   IFNULL(Invoice.ServiceCharge, 0) AS ServiceCharge,
                   IFNULL(Invoice.TotalAmount, 0) AS TotalAmount,
                   IFNULL(Invoice.IsPaid, 0) AS IsPaid
            FROM Booking
            JOIN Client ON Booking.ClientId = Client.Id
            JOIN Room ON Booking.RoomId = Room.Id
            LEFT JOIN Invoice ON Invoice.BookingId = Booking.Id
        """
        if role == 'Client' and client_id:
            query += " WHERE Client.Id = %s ORDER BY Booking.Id DESC"
            cursor.execute(query, (client_id,))
        else:
            query += " ORDER BY Booking.Id DESC"
            cursor.execute(query)

        rows = cursor.fetchall()
        for r in rows:
            r['CheckInDate'] = str(r['CheckInDate'])
            r['CheckOutDate'] = str(r['CheckOutDate'])
            r['RoomCharge'] = float(r['RoomCharge'])
            r['ServiceCharge'] = float(r['ServiceCharge'])
            r['TotalAmount'] = float(r['TotalAmount'])

        cursor.execute("SELECT IFNULL(SUM(TotalAmount), 0) AS total FROM Invoice WHERE IsPaid = 1")
        revenue = float(cursor.fetchone()['total'])

        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows, 'revenue': revenue})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/book', methods=['POST'])
def create_booking():
    data = request.json
    role = data.get('role', 'Guest')
    if role == 'Guest':
        return jsonify({'status': 'error', 'message': 'Гість не може орендувати номер'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO Booking (ClientId, RoomId, CheckInDate, CheckOutDate, Status) VALUES (%s, %s, %s, %s, 'Заброньовано')",
            (data['client_id'], data['room_id'], data['check_in'], data['check_out'])
        )
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'message': 'Номер успішно заброньовано! Оплата при заселенні.'})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/add-service', methods=['POST'])
def order_service():
    data = request.json
    role = data.get('role', 'Guest')
    if role == 'Guest':
        return jsonify({'status': 'error', 'message': 'Авторизуйтеся у системі'})
    db_role = 'Manager' if role == 'Client' else role
    try:
        conn = get_db_connection(db_role)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO ProvidedService (BookingId, ServiceId, Quantity, ProvidedAt) VALUES (%s, %s, %s, NOW())",
            (data['booking_id'], data['service_id'], data['quantity'])
        )
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'message': 'Послугу додано! Суму включено до фінального розрахунку.'})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/checkin/<int:booking_id>', methods=['POST'])
def check_in(booking_id):
    data = request.json
    role = data.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})

    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT Client.FullName, Client.PassportData, IFNULL(Invoice.RoomCharge, 0) AS RoomCharge
            FROM Booking
            JOIN Client ON Booking.ClientId = Client.Id
            LEFT JOIN Invoice ON Invoice.BookingId = Booking.Id
            WHERE Booking.Id = %s
        """, (booking_id,))
        row = cursor.fetchone()

        if not row:
            cursor.close()
            conn.close()
            return jsonify({'status': 'error', 'message': 'Бронювання не знайдено в базі даних'})

        if not row['PassportData'] or not str(row['PassportData']).strip():
            cursor.close()
            conn.close()
            return jsonify({'status': 'error', 'message': 'У профілі клієнта відсутні паспортні дані! Спочатку зареєструйте клієнта з паспортом.'})

        cursor.execute("UPDATE Booking SET Status = 'Заселено' WHERE Id = %s", (booking_id,))
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({
            'status': 'ok',
            'message': f"Клієнта {row['FullName']} (паспорт у системі: {row['PassportData']}) заселено! Оплачено номер: {row['RoomCharge']} грн."
        })
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/checkout/<int:booking_id>', methods=['POST'])
def check_out(booking_id):
    data = request.json
    role = data.get('role', 'Guest')
    if role not in ('Manager', 'Admin'):
        return jsonify({'status': 'error', 'message': 'Доступ заборонено'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT ServiceCharge, TotalAmount FROM Invoice WHERE BookingId = %s", (booking_id,))
        inv = cursor.fetchone()

        cursor.execute("UPDATE Booking SET Status = 'Виселено' WHERE Id = %s", (booking_id,))
        cursor.execute("UPDATE Invoice SET IsPaid = 1 WHERE BookingId = %s", (booking_id,))
        conn.commit()
        cursor.close()
        conn.close()
        srv_pay = inv['ServiceCharge'] if inv else 0
        tot_pay = inv['TotalAmount'] if inv else 0
        return jsonify({
            'status': 'ok',
            'message': f"Ключі здано! Оплачено додаткові послуги: {srv_pay} грн. Загальна сума квитанції: {tot_pay} грн."
        })
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


@app.route('/api/logs', methods=['GET'])
def get_logs():
    role = request.args.get('role', 'Guest')
    if role != 'Admin':
        return jsonify({'status': 'error', 'message': 'Журнал доступний лише Адміністратору'})
    try:
        conn = get_db_connection(role)
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM AllTables_Log ORDER BY LogId DESC LIMIT 40")
        rows = cursor.fetchall()
        for r in rows:
            r['ModifiedTime'] = str(r['ModifiedTime'])
        cursor.close()
        conn.close()
        return jsonify({'status': 'ok', 'data': rows})
    except Error as e:
        return jsonify({'status': 'error', 'message': str(e)})


if __name__ == '__main__':
    init_users_storage()
    app.run(debug=True, port=5000)