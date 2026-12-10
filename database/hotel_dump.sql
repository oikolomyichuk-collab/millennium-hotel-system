-- phpMyAdmin SQL Dump
-- version 4.9.1
-- https://www.phpmyadmin.net/
--
-- Хост: localhost
-- Время создания: Дек 10 2026 г., 07:26
-- Версия сервера: 8.0.17
-- Версия PHP: 7.3.10

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET AUTOCOMMIT = 0;
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- База данных: `hotel`
--

DELIMITER $$
--
-- Процедуры
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `AddNewBooking` (IN `p_client_id` SMALLINT UNSIGNED, IN `p_room_id` SMALLINT UNSIGNED, IN `p_check_in` DATETIME, IN `p_check_out` DATETIME)  BEGIN
    INSERT INTO `Booking` (`ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`)
    VALUES (p_client_id, p_room_id, p_check_in, p_check_out, 'Заброньовано');
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `AddServiceToBooking` (IN `p_booking_id` SMALLINT UNSIGNED, IN `p_service_id` SMALLINT UNSIGNED, IN `p_quantity` TINYINT UNSIGNED)  BEGIN
    INSERT INTO `ProvidedService` (`BookingId`, `ServiceId`, `Quantity`, `ProvidedAt`)
    VALUES (p_booking_id, p_service_id, p_quantity, NOW());
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `BackupHotelDatabase` ()  BEGIN
    DROP TABLE IF EXISTS `RoomCategory_backup`;
    CREATE TABLE `RoomCategory_backup` LIKE `RoomCategory`;
    INSERT INTO `RoomCategory_backup` SELECT * FROM `RoomCategory`;

    DROP TABLE IF EXISTS `Room_backup`;
    CREATE TABLE `Room_backup` LIKE `Room`;
    INSERT INTO `Room_backup` SELECT * FROM `Room`;

    DROP TABLE IF EXISTS `Client_backup`;
    CREATE TABLE `Client_backup` LIKE `Client`;
    INSERT INTO `Client_backup` SELECT * FROM `Client`;

    DROP TABLE IF EXISTS `Booking_backup`;
    CREATE TABLE `Booking_backup` LIKE `Booking`;
    INSERT INTO `Booking_backup` SELECT * FROM `Booking`;

    DROP TABLE IF EXISTS `Service_backup`;
    CREATE TABLE `Service_backup` LIKE `Service`;
    INSERT INTO `Service_backup` SELECT * FROM `Service`;

    DROP TABLE IF EXISTS `ProvidedService_backup`;
    CREATE TABLE `ProvidedService_backup` LIKE `ProvidedService`;
    INSERT INTO `ProvidedService_backup` SELECT * FROM `ProvidedService`;

    DROP TABLE IF EXISTS `Invoice_backup`;
    CREATE TABLE `Invoice_backup` LIKE `Invoice`;
    INSERT INTO `Invoice_backup` SELECT * FROM `Invoice`;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `booking_decrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Booking` SET
        `Status` = CAST(AES_DECRYPT(FROM_BASE64(`Status`), keyValue) AS CHAR);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `booking_encrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Booking` SET
        `Status` = TO_BASE64(AES_ENCRYPT(`Status`, keyValue));
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `CheckInGuest` (IN `p_booking_id` SMALLINT UNSIGNED)  BEGIN
    UPDATE `Booking`
    SET `Status` = 'Заселено'
    WHERE `Id` = p_booking_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `CheckOutAndPay` (IN `p_booking_id` SMALLINT UNSIGNED)  BEGIN
    UPDATE `Booking`
    SET `Status` = 'Виселено'
    WHERE `Id` = p_booking_id;

    UPDATE `Invoice`
    SET `IsPaid` = TRUE
    WHERE `BookingId` = p_booking_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `client_decrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Client` SET
        `Phone` = CAST(AES_DECRYPT(FROM_BASE64(`Phone`), keyValue) AS CHAR),
        `PassportData` = CAST(AES_DECRYPT(FROM_BASE64(`PassportData`), keyValue) AS CHAR),
        `Email` = CAST(AES_DECRYPT(FROM_BASE64(`Email`), keyValue) AS CHAR);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `client_encrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Client` SET
        `Phone` = TO_BASE64(AES_ENCRYPT(`Phone`, keyValue)),
        `PassportData` = TO_BASE64(AES_ENCRYPT(`PassportData`, keyValue)),
        `Email` = TO_BASE64(AES_ENCRYPT(`Email`, keyValue));
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetClientBookingsHistory` (IN `p_client_id` SMALLINT UNSIGNED)  BEGIN
    SELECT 
        `Client`.`FullName`,
        `Room`.`RoomNumber`,
        `Booking`.`CheckInDate`,
        `Booking`.`CheckOutDate`,
        `Booking`.`Status`,
        `Invoice`.`TotalAmount`,
        `Invoice`.`IsPaid`
    FROM `Booking`
    JOIN `Client` ON `Booking`.`ClientId` = `Client`.`Id`
    JOIN `Room` ON `Booking`.`RoomId` = `Room`.`Id`
    LEFT JOIN `Invoice` ON `Invoice`.`BookingId` = `Booking`.`Id`
    WHERE `Client`.`Id` = p_client_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `providedservice_decrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `ProvidedService` SET
        `ProvidedAt` = CAST(AES_DECRYPT(FROM_BASE64(`ProvidedAt`), keyValue) AS CHAR);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `providedservice_encrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `ProvidedService` SET
        `ProvidedAt` = TO_BASE64(AES_ENCRYPT(`ProvidedAt`, keyValue));
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `RestoreHotelDatabase` ()  BEGIN
    SET FOREIGN_KEY_CHECKS = 0;

    TRUNCATE TABLE `Invoice`;
    TRUNCATE TABLE `ProvidedService`;
    TRUNCATE TABLE `Booking`;
    TRUNCATE TABLE `Service`;
    TRUNCATE TABLE `Client`;
    TRUNCATE TABLE `Room`;
    TRUNCATE TABLE `RoomCategory`;

    TRUNCATE TABLE `Booking_clon`;
    TRUNCATE TABLE `Client_clon`;
    TRUNCATE TABLE `ProvidedService_clon`;

    INSERT INTO `RoomCategory` SELECT * FROM `RoomCategory_backup`;
    INSERT INTO `Room` SELECT * FROM `Room_backup`;
    INSERT INTO `Client` SELECT * FROM `Client_backup`;

    UPDATE `Room` SET `Status` = 'Вільний';
    INSERT INTO `Booking` SELECT * FROM `Booking_backup`;

    TRUNCATE TABLE `Room`;
    INSERT INTO `Room` SELECT * FROM `Room_backup`;

    INSERT INTO `Service` SELECT * FROM `Service_backup`;
    INSERT INTO `ProvidedService` SELECT * FROM `ProvidedService_backup`;

    TRUNCATE TABLE `Invoice`;
    INSERT INTO `Invoice` SELECT * FROM `Invoice_backup`;

    SET FOREIGN_KEY_CHECKS = 1;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `service_decrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Service` SET
        `Name` = CAST(AES_DECRYPT(FROM_BASE64(`Name`), keyValue) AS CHAR),
        `Description` = CAST(AES_DECRYPT(FROM_BASE64(`Description`), keyValue) AS CHAR);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `service_encrypt` (IN `keyValue` VARCHAR(50))  BEGIN
    UPDATE `Service` SET
        `Name` = TO_BASE64(AES_ENCRYPT(`Name`, keyValue)),
        `Description` = TO_BASE64(AES_ENCRYPT(`Description`, keyValue));
END$$

--
-- Функции
--
CREATE DEFINER=`root`@`localhost` FUNCTION `CountFreeRoomsByCategory` (`p_category_id` SMALLINT UNSIGNED) RETURNS INT(11) READS SQL DATA
BEGIN
    DECLARE free_count INT;
    SELECT COUNT(*) INTO free_count
    FROM `Room`
    WHERE `CategoryId` = p_category_id AND `Status` = 'Вільний';
    RETURN free_count;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `CountServicesForBooking` (`p_booking_id` SMALLINT UNSIGNED) RETURNS INT(11) READS SQL DATA
BEGIN
    DECLARE services_qty INT;
    SELECT IFNULL(SUM(`Quantity`), 0) INTO services_qty
    FROM `ProvidedService`
    WHERE `BookingId` = p_booking_id;
    RETURN services_qty;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `GetBookingStayDays` (`p_booking_id` SMALLINT UNSIGNED) RETURNS INT(11) READS SQL DATA
BEGIN
    DECLARE stay_days INT;
    SELECT GREATEST(DATEDIFF(`CheckOutDate`, `CheckInDate`), 1) INTO stay_days
    FROM `Booking`
    WHERE `Id` = p_booking_id;
    RETURN IFNULL(stay_days, 0);
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `GetClientTotalSpent` (`p_client_id` SMALLINT UNSIGNED) RETURNS DECIMAL(10,2) READS SQL DATA
BEGIN
    DECLARE client_sum DECIMAL(10,2);
    SELECT IFNULL(SUM(`Invoice`.`TotalAmount`), 0.00) INTO client_sum
    FROM `Invoice`
    JOIN `Booking` ON `Invoice`.`BookingId` = `Booking`.`Id`
    WHERE `Booking`.`ClientId` = p_client_id AND `Invoice`.`IsPaid` = TRUE;
    RETURN client_sum;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `GetTotalPaidRevenue` () RETURNS DECIMAL(10,2) READS SQL DATA
BEGIN
    DECLARE total_rev DECIMAL(10,2);
    SELECT IFNULL(SUM(`TotalAmount`), 0.00) INTO total_rev
    FROM `Invoice`
    WHERE `IsPaid` = TRUE;
    RETURN total_rev;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `additionalservicesforclients`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `additionalservicesforclients` (
`FullName` varchar(50)
,`RoomNumber` varchar(50)
,`Name` varchar(100)
);

-- --------------------------------------------------------

--
-- Структура таблицы `alltables_log`
--

CREATE TABLE `alltables_log` (
  `LogId` int(10) UNSIGNED NOT NULL,
  `TableName` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `RecordId` smallint(5) UNSIGNED NOT NULL,
  `ActionType` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `ChangeDetails` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `ModifiedTime` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `alltables_log`
--

INSERT INTO `alltables_log` (`LogId`, `TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`) VALUES
(1, 'Client', 50, 'INSERT', 'Додано клієнта: Тестовий Клієнт Андрій, тел: +380509998877', '2026-11-15 17:03:30'),
(2, 'Booking', 50, 'INSERT', 'Нове бронювання: клієнт Id=50, номер Id=2, статус: Заброньовано', '2026-11-15 17:03:30'),
(3, 'Invoice', 4, 'INSERT', 'Створено квитанцію для броні Id=50, сума: 2400.00', '2026-11-15 17:03:30'),
(4, 'Booking', 50, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-15 17:03:30'),
(5, 'Room', 2, 'UPDATE', 'Номер 102: статус Вільний -> Орендований', '2026-11-15 17:03:30'),
(6, 'Booking', 50, 'UPDATE', 'Статус змінено з Заселено на Заселено', '2026-11-15 17:03:30'),
(7, 'Room', 2, 'UPDATE', 'Номер 102: статус Орендований -> Орендований', '2026-11-15 17:03:30'),
(8, 'Invoice', 4, 'UPDATE', 'Квитанція Id=4: сума 2400.00 -> 3600.00, оплачено: 0', '2026-11-15 17:03:30'),
(9, 'Booking', 51, 'INSERT', 'Нове бронювання: клієнт Id=2, номер Id=4, статус: Заброньовано', '2026-11-15 17:59:10'),
(10, 'Invoice', 5, 'INSERT', 'Створено квитанцію для броні Id=51, сума: 3600.00', '2026-11-15 17:59:10'),
(11, 'Booking', 51, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-15 18:01:00'),
(12, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Орендований', '2026-11-15 18:01:00'),
(13, 'ProvidedService', 5, 'INSERT', 'Надано послугу Id=1 для броні Id=51, к-сть: 2', '2026-11-15 18:01:55'),
(14, 'Invoice', 5, 'UPDATE', 'Квитанція Id=5: сума 3600.00 -> 4300.00, оплачено: 0', '2026-11-15 18:01:55'),
(15, 'Booking', 51, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-15 18:02:35'),
(16, 'Room', 4, 'UPDATE', 'Номер 104: статус Орендований -> Вільний', '2026-11-15 18:02:35'),
(17, 'Invoice', 5, 'UPDATE', 'Квитанція Id=5: сума 4300.00 -> 4300.00, оплачено: 1', '2026-11-15 18:02:35'),
(18, 'Client', 1, 'UPDATE', 'Оновлено дані клієнта: Захаренко Дмитро Іванович, тел: +380501234567 -> bhoRQ5l+xF0uagn0FhsVTw==', '2026-11-15 21:46:36'),
(19, 'Client', 2, 'UPDATE', 'Оновлено дані клієнта: Коваленко Олена Петрівна, тел: +380679876543 -> ZDgnZ5YQPcHHag+wFln0yg==', '2026-11-15 21:46:36'),
(20, 'Client', 3, 'UPDATE', 'Оновлено дані клієнта: Мельник Іван Сергійович, тел: +380931112233 -> /gY9PLKIiYdWWnHz2ifPtA==', '2026-11-15 21:46:36'),
(21, 'Client', 50, 'UPDATE', 'Оновлено дані клієнта: Тестовий Клієнт Андрій, тел: +380509998877 -> TGRT8smsKZ0UODAnl86RZg==', '2026-11-15 21:46:36'),
(22, 'Booking', 1, 'UPDATE', 'Статус змінено з Заселено на 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:46:36'),
(23, 'Booking', 2, 'UPDATE', 'Статус змінено з Заселено на 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:46:36'),
(24, 'Booking', 3, 'UPDATE', 'Статус змінено з Заселено на 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:46:36'),
(25, 'Booking', 50, 'UPDATE', 'Статус змінено з Заселено на 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:46:36'),
(26, 'Booking', 51, 'UPDATE', 'Статус змінено з Виселено на mNoFMIKp8Z54U0OfPp4rCaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:46:36'),
(27, 'Service', 1, 'UPDATE', 'Послуга UyX2Wb0IAJnIBHDPWbQ3U6FXKr4QGmJ9D3TAUti2jMg=: ціна 350 -> 350', '2026-11-15 21:46:36'),
(28, 'Service', 2, 'UPDATE', 'Послуга AFxmD2q2j6CL75m8hcdowg==: ціна 500 -> 500', '2026-11-15 21:46:36'),
(29, 'Service', 3, 'UPDATE', 'Послуга v7P+L4ap7ZWQ3/XOuzLriQ==: ціна 550 -> 550', '2026-11-15 21:46:36'),
(30, 'Service', 4, 'UPDATE', 'Послуга Q2aUVSs2oDXGDuaZQASs9+S3WhJR0J79q9yTA1KjKN7sLUAKMc9eID5VfDUutDyz: ціна 250 -> 250', '2026-11-15 21:46:36'),
(31, 'Service', 5, 'UPDATE', 'Послуга /+aCi5qMYq53wWlJQKCzJ6FXKr4QGmJ9D3TAUti2jMg=: ціна 600 -> 600', '2026-11-15 21:46:36'),
(32, 'Service', 6, 'UPDATE', 'Послуга DqcyD77ZhhDH4n3oWW5DoTCr8yvdUhHzeJl8b/CgIb91RoSYLS+WicobgCWU41cA: ціна 300 -> 300', '2026-11-15 21:46:36'),
(33, 'Service', 7, 'UPDATE', 'Послуга hvk2OT7PnDaq78I7uiz4KMJE4DGkkNmDvTG3cKZ1WR0EKqZNuF1m6eyc7gHA+iJY: ціна 800 -> 800', '2026-11-15 21:46:36'),
(34, 'ProvidedService', 1, 'UPDATE', 'Оновлено послугу Id=1: к-сть 2 -> 2', '2026-11-15 21:46:36'),
(35, 'ProvidedService', 2, 'UPDATE', 'Оновлено послугу Id=4: к-сть 1 -> 1', '2026-11-15 21:46:36'),
(36, 'ProvidedService', 3, 'UPDATE', 'Оновлено послугу Id=5: к-сть 1 -> 1', '2026-11-15 21:46:36'),
(37, 'ProvidedService', 4, 'UPDATE', 'Оновлено послугу Id=2: к-сть 1 -> 1', '2026-11-15 21:46:36'),
(38, 'ProvidedService', 5, 'UPDATE', 'Оновлено послугу Id=1: к-сть 2 -> 2', '2026-11-15 21:46:36'),
(39, 'Client', 1, 'UPDATE', 'Оновлено дані клієнта: Захаренко Дмитро Іванович, тел: bhoRQ5l+xF0uagn0FhsVTw== -> +380501234567', '2026-11-15 21:49:14'),
(40, 'Client', 2, 'UPDATE', 'Оновлено дані клієнта: Коваленко Олена Петрівна, тел: ZDgnZ5YQPcHHag+wFln0yg== -> +380679876543', '2026-11-15 21:49:14'),
(41, 'Client', 3, 'UPDATE', 'Оновлено дані клієнта: Мельник Іван Сергійович, тел: /gY9PLKIiYdWWnHz2ifPtA== -> +380931112233', '2026-11-15 21:49:14'),
(42, 'Client', 50, 'UPDATE', 'Оновлено дані клієнта: Тестовий Клієнт Андрій, тел: TGRT8smsKZ0UODAnl86RZg== -> +380509998877', '2026-11-15 21:49:14'),
(43, 'Booking', 1, 'UPDATE', 'Статус змінено з 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg= на Заселено', '2026-11-15 21:49:14'),
(44, 'Room', 11, 'UPDATE', 'Номер 301: статус Орендований -> Орендований', '2026-11-15 21:49:14'),
(45, 'Booking', 2, 'UPDATE', 'Статус змінено з 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg= на Заселено', '2026-11-15 21:49:14'),
(46, 'Room', 1, 'UPDATE', 'Номер 101: статус Орендований -> Орендований', '2026-11-15 21:49:14'),
(47, 'Booking', 3, 'UPDATE', 'Статус змінено з 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg= на Заселено', '2026-11-15 21:49:14'),
(48, 'Room', 3, 'UPDATE', 'Номер 103: статус Орендований -> Орендований', '2026-11-15 21:49:14'),
(49, 'Booking', 50, 'UPDATE', 'Статус змінено з 7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg= на Заселено', '2026-11-15 21:49:14'),
(50, 'Room', 2, 'UPDATE', 'Номер 102: статус Орендований -> Орендований', '2026-11-15 21:49:14'),
(51, 'Booking', 51, 'UPDATE', 'Статус змінено з mNoFMIKp8Z54U0OfPp4rCaFXKr4QGmJ9D3TAUti2jMg= на Виселено', '2026-11-15 21:49:14'),
(52, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Вільний', '2026-11-15 21:49:14'),
(53, 'Service', 1, 'UPDATE', 'Послуга Сніданок: ціна 350 -> 350', '2026-11-15 21:49:14'),
(54, 'Service', 2, 'UPDATE', 'Послуга Обід: ціна 500 -> 500', '2026-11-15 21:49:14'),
(55, 'Service', 3, 'UPDATE', 'Послуга Вечеря: ціна 550 -> 550', '2026-11-15 21:49:14'),
(56, 'Service', 4, 'UPDATE', 'Послуга Прання та прасування: ціна 250 -> 250', '2026-11-15 21:49:14'),
(57, 'Service', 5, 'UPDATE', 'Послуга Трансфер: ціна 600 -> 600', '2026-11-15 21:49:14'),
(58, 'Service', 6, 'UPDATE', 'Послуга Позапланове прибирання: ціна 300 -> 300', '2026-11-15 21:49:14'),
(59, 'Service', 7, 'UPDATE', 'Послуга Екскурсія від готелю: ціна 800 -> 800', '2026-11-15 21:49:14'),
(60, 'ProvidedService', 1, 'UPDATE', 'Оновлено послугу Id=1: к-сть 2 -> 2', '2026-11-15 21:49:14'),
(61, 'ProvidedService', 2, 'UPDATE', 'Оновлено послугу Id=4: к-сть 1 -> 1', '2026-11-15 21:49:14'),
(62, 'ProvidedService', 3, 'UPDATE', 'Оновлено послугу Id=5: к-сть 1 -> 1', '2026-11-15 21:49:14'),
(63, 'ProvidedService', 4, 'UPDATE', 'Оновлено послугу Id=2: к-сть 1 -> 1', '2026-11-15 21:49:14'),
(64, 'ProvidedService', 5, 'UPDATE', 'Оновлено послугу Id=1: к-сть 2 -> 2', '2026-11-15 21:49:14'),
(65, 'Booking', 52, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=4, статус: Заброньовано', '2026-11-15 22:19:24'),
(66, 'Invoice', 6, 'INSERT', 'Створено квитанцію для броні Id=52, сума: 2400.00', '2026-11-15 22:19:24'),
(67, 'Service', 7, 'DELETE', 'Видалено послугу: Екскурсія від готелю', '2026-11-15 22:28:43'),
(68, 'Invoice', 1, 'DELETE', 'Видалено квитанцію Id=1 на суму 10950.00', '2026-11-15 22:29:09'),
(69, 'Invoice', 2, 'DELETE', 'Видалено квитанцію Id=2 на суму 4200.00', '2026-11-15 22:29:09'),
(70, 'Invoice', 3, 'DELETE', 'Видалено квитанцію Id=3 на суму 2900.00', '2026-11-15 22:29:09'),
(71, 'Invoice', 4, 'DELETE', 'Видалено квитанцію Id=4 на суму 3600.00', '2026-11-15 22:29:09'),
(72, 'Invoice', 5, 'DELETE', 'Видалено квитанцію Id=5 на суму 4300.00', '2026-11-15 22:29:09'),
(73, 'Invoice', 6, 'DELETE', 'Видалено квитанцію Id=6 на суму 2400.00', '2026-11-15 22:29:09'),
(74, 'ProvidedService', 1, 'DELETE', 'Скасовано надану послугу Id=1 для броні Id=1', '2026-11-15 22:29:09'),
(75, 'ProvidedService', 2, 'DELETE', 'Скасовано надану послугу Id=4 для броні Id=1', '2026-11-15 22:29:09'),
(76, 'ProvidedService', 3, 'DELETE', 'Скасовано надану послугу Id=5 для броні Id=2', '2026-11-15 22:29:09'),
(77, 'ProvidedService', 4, 'DELETE', 'Скасовано надану послугу Id=2 для броні Id=3', '2026-11-15 22:29:09'),
(78, 'ProvidedService', 5, 'DELETE', 'Скасовано надану послугу Id=1 для броні Id=51', '2026-11-15 22:29:09'),
(79, 'Booking', 1, 'DELETE', 'Видалено бронювання клієнта Id=1', '2026-11-15 22:29:09'),
(80, 'Booking', 2, 'DELETE', 'Видалено бронювання клієнта Id=2', '2026-11-15 22:29:09'),
(81, 'Booking', 3, 'DELETE', 'Видалено бронювання клієнта Id=3', '2026-11-15 22:29:09'),
(82, 'Booking', 50, 'DELETE', 'Видалено бронювання клієнта Id=50', '2026-11-15 22:29:09'),
(83, 'Booking', 51, 'DELETE', 'Видалено бронювання клієнта Id=2', '2026-11-15 22:29:09'),
(84, 'Booking', 52, 'DELETE', 'Видалено бронювання клієнта Id=1', '2026-11-15 22:29:09'),
(85, 'Service', 1, 'DELETE', 'Видалено послугу: Сніданок', '2026-11-15 22:29:09'),
(86, 'Service', 2, 'DELETE', 'Видалено послугу: Обід', '2026-11-15 22:29:09'),
(87, 'Service', 3, 'DELETE', 'Видалено послугу: Вечеря', '2026-11-15 22:29:09'),
(88, 'Service', 4, 'DELETE', 'Видалено послугу: Прання та прасування', '2026-11-15 22:29:09'),
(89, 'Service', 5, 'DELETE', 'Видалено послугу: Трансфер', '2026-11-15 22:29:09'),
(90, 'Service', 6, 'DELETE', 'Видалено послугу: Позапланове прибирання', '2026-11-15 22:29:09'),
(91, 'Client', 1, 'DELETE', 'Видалено клієнта: Захаренко Дмитро Іванович', '2026-11-15 22:29:09'),
(92, 'Client', 2, 'DELETE', 'Видалено клієнта: Коваленко Олена Петрівна', '2026-11-15 22:29:09'),
(93, 'Client', 3, 'DELETE', 'Видалено клієнта: Мельник Іван Сергійович', '2026-11-15 22:29:09'),
(94, 'Client', 50, 'DELETE', 'Видалено клієнта: Тестовий Клієнт Андрій', '2026-11-15 22:29:09'),
(95, 'Room', 1, 'DELETE', 'Видалено номер: 101', '2026-11-15 22:29:09'),
(96, 'Room', 2, 'DELETE', 'Видалено номер: 102', '2026-11-15 22:29:09'),
(97, 'Room', 3, 'DELETE', 'Видалено номер: 103', '2026-11-15 22:29:09'),
(98, 'Room', 4, 'DELETE', 'Видалено номер: 104', '2026-11-15 22:29:09'),
(99, 'Room', 5, 'DELETE', 'Видалено номер: 105', '2026-11-15 22:29:09'),
(100, 'Room', 6, 'DELETE', 'Видалено номер: 201', '2026-11-15 22:29:09'),
(101, 'Room', 7, 'DELETE', 'Видалено номер: 202', '2026-11-15 22:29:09'),
(102, 'Room', 8, 'DELETE', 'Видалено номер: 203', '2026-11-15 22:29:09'),
(103, 'Room', 9, 'DELETE', 'Видалено номер: 204', '2026-11-15 22:29:09'),
(104, 'Room', 10, 'DELETE', 'Видалено номер: 205', '2026-11-15 22:29:09'),
(105, 'Room', 11, 'DELETE', 'Видалено номер: 301', '2026-11-15 22:29:09'),
(106, 'Room', 12, 'DELETE', 'Видалено номер: 302', '2026-11-15 22:29:09'),
(107, 'Room', 13, 'DELETE', 'Видалено номер: 303', '2026-11-15 22:29:09'),
(108, 'Room', 14, 'DELETE', 'Видалено номер: 304', '2026-11-15 22:29:09'),
(109, 'Room', 15, 'DELETE', 'Видалено номер: 305', '2026-11-15 22:29:09'),
(110, 'RoomCategory', 1, 'DELETE', 'Видалено категорію: Стандарт двомісний', '2026-11-15 22:29:09'),
(111, 'RoomCategory', 2, 'DELETE', 'Видалено категорію: Стандарт чотиримісний', '2026-11-15 22:29:09'),
(112, 'RoomCategory', 3, 'DELETE', 'Видалено категорію: Люкс двомісний', '2026-11-15 22:29:09'),
(113, 'RoomCategory', 4, 'DELETE', 'Видалено категорію: Люкс чотиримісний', '2026-11-15 22:29:09'),
(114, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:29:09'),
(115, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:29:09'),
(116, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:29:09'),
(117, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:29:09'),
(118, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:29:09'),
(119, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:29:09'),
(120, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:29:09'),
(121, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:29:09'),
(122, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:29:09'),
(123, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:29:09'),
(124, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:29:09'),
(125, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:29:09'),
(126, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:29:09'),
(127, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:29:09'),
(128, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:29:09'),
(129, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:29:09'),
(130, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:29:09'),
(131, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:29:09'),
(132, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:29:09'),
(134, 'Room', 1, 'DELETE', 'Видалено номер: 101', '2026-11-15 22:29:21'),
(135, 'Room', 2, 'DELETE', 'Видалено номер: 102', '2026-11-15 22:29:21'),
(136, 'Room', 3, 'DELETE', 'Видалено номер: 103', '2026-11-15 22:29:21'),
(137, 'Room', 4, 'DELETE', 'Видалено номер: 104', '2026-11-15 22:29:21'),
(138, 'Room', 5, 'DELETE', 'Видалено номер: 105', '2026-11-15 22:29:21'),
(139, 'Room', 6, 'DELETE', 'Видалено номер: 201', '2026-11-15 22:29:21'),
(140, 'Room', 7, 'DELETE', 'Видалено номер: 202', '2026-11-15 22:29:21'),
(141, 'Room', 8, 'DELETE', 'Видалено номер: 203', '2026-11-15 22:29:21'),
(142, 'Room', 9, 'DELETE', 'Видалено номер: 204', '2026-11-15 22:29:21'),
(143, 'Room', 10, 'DELETE', 'Видалено номер: 205', '2026-11-15 22:29:21'),
(144, 'Room', 11, 'DELETE', 'Видалено номер: 301', '2026-11-15 22:29:21'),
(145, 'Room', 12, 'DELETE', 'Видалено номер: 302', '2026-11-15 22:29:21'),
(146, 'Room', 13, 'DELETE', 'Видалено номер: 303', '2026-11-15 22:29:21'),
(147, 'Room', 14, 'DELETE', 'Видалено номер: 304', '2026-11-15 22:29:21'),
(148, 'Room', 15, 'DELETE', 'Видалено номер: 305', '2026-11-15 22:29:21'),
(149, 'RoomCategory', 1, 'DELETE', 'Видалено категорію: Стандарт двомісний', '2026-11-15 22:29:21'),
(150, 'RoomCategory', 2, 'DELETE', 'Видалено категорію: Стандарт чотиримісний', '2026-11-15 22:29:21'),
(151, 'RoomCategory', 3, 'DELETE', 'Видалено категорію: Люкс двомісний', '2026-11-15 22:29:21'),
(152, 'RoomCategory', 4, 'DELETE', 'Видалено категорію: Люкс чотиримісний', '2026-11-15 22:29:21'),
(153, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:29:21'),
(154, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:29:21'),
(155, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:29:21'),
(156, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:29:21'),
(157, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:29:21'),
(158, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:29:21'),
(159, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:29:21'),
(160, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:29:21'),
(161, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:29:21'),
(162, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:29:21'),
(163, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:29:21'),
(164, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:29:21'),
(165, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:29:21'),
(166, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:29:21'),
(167, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:29:21'),
(168, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:29:21'),
(169, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:29:21'),
(170, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:29:21'),
(171, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:29:21'),
(173, 'Room', 1, 'DELETE', 'Видалено номер: 101', '2026-11-15 22:29:27'),
(174, 'Room', 2, 'DELETE', 'Видалено номер: 102', '2026-11-15 22:29:27'),
(175, 'Room', 3, 'DELETE', 'Видалено номер: 103', '2026-11-15 22:29:27'),
(176, 'Room', 4, 'DELETE', 'Видалено номер: 104', '2026-11-15 22:29:27'),
(177, 'Room', 5, 'DELETE', 'Видалено номер: 105', '2026-11-15 22:29:27'),
(178, 'Room', 6, 'DELETE', 'Видалено номер: 201', '2026-11-15 22:29:27'),
(179, 'Room', 7, 'DELETE', 'Видалено номер: 202', '2026-11-15 22:29:27'),
(180, 'Room', 8, 'DELETE', 'Видалено номер: 203', '2026-11-15 22:29:27'),
(181, 'Room', 9, 'DELETE', 'Видалено номер: 204', '2026-11-15 22:29:27'),
(182, 'Room', 10, 'DELETE', 'Видалено номер: 205', '2026-11-15 22:29:27'),
(183, 'Room', 11, 'DELETE', 'Видалено номер: 301', '2026-11-15 22:29:27'),
(184, 'Room', 12, 'DELETE', 'Видалено номер: 302', '2026-11-15 22:29:27'),
(185, 'Room', 13, 'DELETE', 'Видалено номер: 303', '2026-11-15 22:29:27'),
(186, 'Room', 14, 'DELETE', 'Видалено номер: 304', '2026-11-15 22:29:27'),
(187, 'Room', 15, 'DELETE', 'Видалено номер: 305', '2026-11-15 22:29:27'),
(188, 'RoomCategory', 1, 'DELETE', 'Видалено категорію: Стандарт двомісний', '2026-11-15 22:29:27'),
(189, 'RoomCategory', 2, 'DELETE', 'Видалено категорію: Стандарт чотиримісний', '2026-11-15 22:29:27'),
(190, 'RoomCategory', 3, 'DELETE', 'Видалено категорію: Люкс двомісний', '2026-11-15 22:29:27'),
(191, 'RoomCategory', 4, 'DELETE', 'Видалено категорію: Люкс чотиримісний', '2026-11-15 22:29:27'),
(192, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:29:27'),
(193, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:29:27'),
(194, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:29:27'),
(195, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:29:27'),
(196, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:29:27'),
(197, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:29:27'),
(198, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:29:27'),
(199, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:29:27'),
(200, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:29:27'),
(201, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:29:27'),
(202, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:29:27'),
(203, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:29:27'),
(204, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:29:27'),
(205, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:29:27'),
(206, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:29:27'),
(207, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:29:27'),
(208, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:29:27'),
(209, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:29:27'),
(210, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:29:27'),
(212, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:31:20'),
(213, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:31:20'),
(214, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:31:20'),
(215, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:31:20'),
(216, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:31:20'),
(217, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:31:20'),
(218, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:31:20'),
(219, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:31:20'),
(220, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:31:20'),
(221, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:31:20'),
(222, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:31:20'),
(223, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:31:20'),
(224, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:31:20'),
(225, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:31:20'),
(226, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:31:20'),
(227, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:31:20'),
(228, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:31:20'),
(229, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:31:20'),
(230, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:31:20'),
(231, 'Client', 1, 'INSERT', 'Додано клієнта: Захаренко Дмитро Іванович, тел: +380501234567', '2026-11-15 22:31:20'),
(232, 'Client', 2, 'INSERT', 'Додано клієнта: Коваленко Олена Петрівна, тел: +380679876543', '2026-11-15 22:31:20'),
(233, 'Client', 3, 'INSERT', 'Додано клієнта: Мельник Іван Сергійович, тел: +380931112233', '2026-11-15 22:31:20'),
(234, 'Client', 50, 'INSERT', 'Додано клієнта: Тестовий Клієнт Андрій, тел: +380509998877', '2026-11-15 22:31:20'),
(235, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:31:30'),
(236, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:31:30'),
(237, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:31:30'),
(238, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:31:30'),
(239, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:31:30'),
(240, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:31:30'),
(241, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:31:30'),
(242, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:31:30'),
(243, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:31:30'),
(244, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:31:30'),
(245, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:31:30'),
(246, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:31:30'),
(247, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:31:30'),
(248, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:31:30'),
(249, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:31:30'),
(250, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:31:30'),
(251, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:31:30'),
(252, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:31:30'),
(253, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:31:30'),
(254, 'Client', 1, 'INSERT', 'Додано клієнта: Захаренко Дмитро Іванович, тел: +380501234567', '2026-11-15 22:31:30'),
(255, 'Client', 2, 'INSERT', 'Додано клієнта: Коваленко Олена Петрівна, тел: +380679876543', '2026-11-15 22:31:30'),
(256, 'Client', 3, 'INSERT', 'Додано клієнта: Мельник Іван Сергійович, тел: +380931112233', '2026-11-15 22:31:30'),
(257, 'Client', 50, 'INSERT', 'Додано клієнта: Тестовий Клієнт Андрій, тел: +380509998877', '2026-11-15 22:31:30'),
(258, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:32:16'),
(259, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:32:16'),
(260, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:32:16'),
(261, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:32:16'),
(262, 'Client', 1, 'INSERT', 'Додано клієнта: Захаренко Дмитро Іванович, тел: +380501234567', '2026-11-15 22:32:16'),
(263, 'Client', 2, 'INSERT', 'Додано клієнта: Коваленко Олена Петрівна, тел: +380679876543', '2026-11-15 22:32:16'),
(264, 'Client', 3, 'INSERT', 'Додано клієнта: Мельник Іван Сергійович, тел: +380931112233', '2026-11-15 22:32:16'),
(265, 'Client', 50, 'INSERT', 'Додано клієнта: Тестовий Клієнт Андрій, тел: +380509998877', '2026-11-15 22:32:16'),
(267, 'RoomCategory', 1, 'INSERT', 'Додано категорію: Стандарт двомісний, ціна: 1200', '2026-11-15 22:33:16'),
(268, 'RoomCategory', 2, 'INSERT', 'Додано категорію: Стандарт чотиримісний, ціна: 1800', '2026-11-15 22:33:16'),
(269, 'RoomCategory', 3, 'INSERT', 'Додано категорію: Люкс двомісний, ціна: 2500', '2026-11-15 22:33:16'),
(270, 'RoomCategory', 4, 'INSERT', 'Додано категорію: Люкс чотиримісний, ціна: 4000', '2026-11-15 22:33:16'),
(271, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:33:16'),
(272, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:33:16'),
(273, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:33:16'),
(274, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:33:16'),
(275, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:33:16'),
(276, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:33:16'),
(277, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:33:16'),
(278, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:33:16'),
(279, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:33:16'),
(280, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:33:16'),
(281, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:33:16'),
(282, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:33:16'),
(283, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:33:16'),
(284, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:33:16'),
(285, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:33:16'),
(286, 'Client', 1, 'INSERT', 'Додано клієнта: Захаренко Дмитро Іванович, тел: +380501234567', '2026-11-15 22:33:16'),
(287, 'Client', 2, 'INSERT', 'Додано клієнта: Коваленко Олена Петрівна, тел: +380679876543', '2026-11-15 22:33:16'),
(288, 'Client', 3, 'INSERT', 'Додано клієнта: Мельник Іван Сергійович, тел: +380931112233', '2026-11-15 22:33:16'),
(289, 'Client', 50, 'INSERT', 'Додано клієнта: Тестовий Клієнт Андрій, тел: +380509998877', '2026-11-15 22:33:16'),
(290, 'Room', 1, 'UPDATE', 'Номер 101: статус Орендований -> Вільний', '2026-11-15 22:33:16'),
(291, 'Room', 2, 'UPDATE', 'Номер 102: статус Орендований -> Вільний', '2026-11-15 22:33:16'),
(292, 'Room', 3, 'UPDATE', 'Номер 103: статус Орендований -> Вільний', '2026-11-15 22:33:16'),
(293, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(294, 'Room', 5, 'UPDATE', 'Номер 105: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(295, 'Room', 6, 'UPDATE', 'Номер 201: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(296, 'Room', 7, 'UPDATE', 'Номер 202: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(297, 'Room', 8, 'UPDATE', 'Номер 203: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(298, 'Room', 9, 'UPDATE', 'Номер 204: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(299, 'Room', 10, 'UPDATE', 'Номер 205: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(300, 'Room', 11, 'UPDATE', 'Номер 301: статус Орендований -> Вільний', '2026-11-15 22:33:16'),
(301, 'Room', 12, 'UPDATE', 'Номер 302: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(302, 'Room', 13, 'UPDATE', 'Номер 303: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(303, 'Room', 14, 'UPDATE', 'Номер 304: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(304, 'Room', 15, 'UPDATE', 'Номер 305: статус Вільний -> Вільний', '2026-11-15 22:33:16'),
(305, 'Booking', 1, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=11, статус: Заселено', '2026-11-15 22:33:16'),
(306, 'Invoice', 1, 'INSERT', 'Створено квитанцію для броні Id=1, сума: 10000.00', '2026-11-15 22:33:16'),
(307, 'Booking', 2, 'INSERT', 'Нове бронювання: клієнт Id=2, номер Id=1, статус: Заселено', '2026-11-15 22:33:16'),
(308, 'Invoice', 2, 'INSERT', 'Створено квитанцію для броні Id=2, сума: 3600.00', '2026-11-15 22:33:16'),
(309, 'Booking', 3, 'INSERT', 'Нове бронювання: клієнт Id=3, номер Id=3, статус: Заселено', '2026-11-15 22:33:16'),
(310, 'Invoice', 3, 'INSERT', 'Створено квитанцію для броні Id=3, сума: 2400.00', '2026-11-15 22:33:16'),
(311, 'Booking', 50, 'INSERT', 'Нове бронювання: клієнт Id=50, номер Id=2, статус: Заселено', '2026-11-15 22:33:16'),
(312, 'Invoice', 4, 'INSERT', 'Створено квитанцію для броні Id=50, сума: 3600.00', '2026-11-15 22:33:16'),
(313, 'Booking', 51, 'INSERT', 'Нове бронювання: клієнт Id=2, номер Id=4, статус: Виселено', '2026-11-15 22:33:16'),
(314, 'Invoice', 5, 'INSERT', 'Створено квитанцію для броні Id=51, сума: 3600.00', '2026-11-15 22:33:16'),
(315, 'Booking', 52, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=4, статус: Заброньовано', '2026-11-15 22:33:16'),
(316, 'Invoice', 6, 'INSERT', 'Створено квитанцію для броні Id=52, сума: 2400.00', '2026-11-15 22:33:16'),
(317, 'Room', 1, 'INSERT', 'Додано номер: 101, поверх: 1', '2026-11-15 22:33:16'),
(318, 'Room', 2, 'INSERT', 'Додано номер: 102, поверх: 1', '2026-11-15 22:33:16'),
(319, 'Room', 3, 'INSERT', 'Додано номер: 103, поверх: 1', '2026-11-15 22:33:16'),
(320, 'Room', 4, 'INSERT', 'Додано номер: 104, поверх: 1', '2026-11-15 22:33:16'),
(321, 'Room', 5, 'INSERT', 'Додано номер: 105, поверх: 1', '2026-11-15 22:33:16'),
(322, 'Room', 6, 'INSERT', 'Додано номер: 201, поверх: 2', '2026-11-15 22:33:16'),
(323, 'Room', 7, 'INSERT', 'Додано номер: 202, поверх: 2', '2026-11-15 22:33:16'),
(324, 'Room', 8, 'INSERT', 'Додано номер: 203, поверх: 2', '2026-11-15 22:33:16'),
(325, 'Room', 9, 'INSERT', 'Додано номер: 204, поверх: 2', '2026-11-15 22:33:16'),
(326, 'Room', 10, 'INSERT', 'Додано номер: 205, поверх: 2', '2026-11-15 22:33:16'),
(327, 'Room', 11, 'INSERT', 'Додано номер: 301, поверх: 3', '2026-11-15 22:33:16'),
(328, 'Room', 12, 'INSERT', 'Додано номер: 302, поверх: 3', '2026-11-15 22:33:16'),
(329, 'Room', 13, 'INSERT', 'Додано номер: 303, поверх: 3', '2026-11-15 22:33:16'),
(330, 'Room', 14, 'INSERT', 'Додано номер: 304, поверх: 3', '2026-11-15 22:33:16'),
(331, 'Room', 15, 'INSERT', 'Додано номер: 305, поверх: 3', '2026-11-15 22:33:16'),
(332, 'Service', 1, 'INSERT', 'Додано послугу: Сніданок, ціна: 350', '2026-11-15 22:33:16'),
(333, 'Service', 2, 'INSERT', 'Додано послугу: Обід, ціна: 500', '2026-11-15 22:33:16'),
(334, 'Service', 3, 'INSERT', 'Додано послугу: Вечеря, ціна: 550', '2026-11-15 22:33:16'),
(335, 'Service', 4, 'INSERT', 'Додано послугу: Прання та прасування, ціна: 250', '2026-11-15 22:33:16'),
(336, 'Service', 5, 'INSERT', 'Додано послугу: Трансфер, ціна: 600', '2026-11-15 22:33:16'),
(337, 'Service', 6, 'INSERT', 'Додано послугу: Позапланове прибирання, ціна: 300', '2026-11-15 22:33:16'),
(338, 'Service', 7, 'INSERT', 'Додано послугу: Екскурсія від готелю, ціна: 800', '2026-11-15 22:33:16'),
(339, 'ProvidedService', 1, 'INSERT', 'Надано послугу Id=1 для броні Id=1, к-сть: 2', '2026-11-15 22:33:16'),
(340, 'Invoice', 1, 'UPDATE', 'Квитанція Id=1: сума 10000.00 -> 10700.00, оплачено: 0', '2026-11-15 22:33:16'),
(341, 'ProvidedService', 2, 'INSERT', 'Надано послугу Id=4 для броні Id=1, к-сть: 1', '2026-11-15 22:33:16'),
(342, 'Invoice', 1, 'UPDATE', 'Квитанція Id=1: сума 10700.00 -> 10950.00, оплачено: 0', '2026-11-15 22:33:16'),
(343, 'ProvidedService', 3, 'INSERT', 'Надано послугу Id=5 для броні Id=2, к-сть: 1', '2026-11-15 22:33:16'),
(344, 'Invoice', 2, 'UPDATE', 'Квитанція Id=2: сума 3600.00 -> 4200.00, оплачено: 0', '2026-11-15 22:33:16'),
(345, 'ProvidedService', 4, 'INSERT', 'Надано послугу Id=2 для броні Id=3, к-сть: 1', '2026-11-15 22:33:16'),
(346, 'Invoice', 3, 'UPDATE', 'Квитанція Id=3: сума 2400.00 -> 2900.00, оплачено: 0', '2026-11-15 22:33:16'),
(347, 'ProvidedService', 5, 'INSERT', 'Надано послугу Id=1 для броні Id=51, к-сть: 2', '2026-11-15 22:33:16'),
(348, 'Invoice', 5, 'UPDATE', 'Квитанція Id=5: сума 3600.00 -> 4300.00, оплачено: 0', '2026-11-15 22:33:16'),
(349, 'Invoice', 1, 'INSERT', 'Створено квитанцію для броні Id=1, сума: 10950.00', '2026-11-15 22:33:16'),
(350, 'Invoice', 2, 'INSERT', 'Створено квитанцію для броні Id=2, сума: 4200.00', '2026-11-15 22:33:16'),
(351, 'Invoice', 3, 'INSERT', 'Створено квитанцію для броні Id=3, сума: 2900.00', '2026-11-15 22:33:16'),
(352, 'Invoice', 4, 'INSERT', 'Створено квитанцію для броні Id=50, сума: 3600.00', '2026-11-15 22:33:16'),
(353, 'Invoice', 5, 'INSERT', 'Створено квитанцію для броні Id=51, сума: 4300.00', '2026-11-15 22:33:16'),
(354, 'Invoice', 6, 'INSERT', 'Створено квитанцію для броні Id=52, сума: 2400.00', '2026-11-15 22:33:16'),
(355, 'Client', 51, 'INSERT', 'Додано клієнта: Коломийчук Олександр Ігорович, тел: +380786453211', '2026-11-16 13:26:56'),
(356, 'Booking', 53, 'INSERT', 'Нове бронювання: клієнт Id=51, номер Id=12, статус: Заброньовано', '2026-11-16 13:27:35'),
(357, 'Invoice', 7, 'INSERT', 'Створено квитанцію для броні Id=53, сума: 15000.00', '2026-11-16 13:27:35'),
(358, 'ProvidedService', 6, 'INSERT', 'Надано послугу Id=5 для броні Id=53, к-сть: 1', '2026-11-16 13:27:44'),
(359, 'Invoice', 7, 'UPDATE', 'Квитанція Id=7: сума 15000.00 -> 15600.00, оплачено: 0', '2026-11-16 13:27:44'),
(360, 'Booking', 54, 'INSERT', 'Нове бронювання: клієнт Id=51, номер Id=4, статус: Заброньовано', '2026-11-16 13:28:06'),
(361, 'Invoice', 8, 'INSERT', 'Створено квитанцію для броні Id=54, сума: 7200.00', '2026-11-16 13:28:06'),
(362, 'Booking', 52, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 13:31:33'),
(363, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Орендований', '2026-11-16 13:31:33'),
(364, 'Booking', 52, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 13:31:35'),
(365, 'Room', 4, 'UPDATE', 'Номер 104: статус Орендований -> Вільний', '2026-11-16 13:31:35'),
(366, 'Invoice', 6, 'UPDATE', 'Квитанція Id=6: сума 2400.00 -> 2400.00, оплачено: 1', '2026-11-16 13:31:35'),
(367, 'Booking', 54, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 13:32:18'),
(368, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Орендований', '2026-11-16 13:32:18'),
(369, 'Booking', 54, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 13:32:21'),
(370, 'Room', 4, 'UPDATE', 'Номер 104: статус Орендований -> Вільний', '2026-11-16 13:32:21'),
(371, 'Invoice', 8, 'UPDATE', 'Квитанція Id=8: сума 7200.00 -> 7200.00, оплачено: 1', '2026-11-16 13:32:21'),
(372, 'Booking', 55, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=4, статус: Заброньовано', '2026-11-16 13:32:25'),
(373, 'Invoice', 9, 'INSERT', 'Створено квитанцію для броні Id=55, сума: 3600.00', '2026-11-16 13:32:25'),
(374, 'Booking', 56, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=4, статус: Заброньовано', '2026-11-16 15:48:11'),
(375, 'Invoice', 10, 'INSERT', 'Створено квитанцію для броні Id=56, сума: 3600.00', '2026-11-16 15:48:11'),
(376, 'Client', 52, 'INSERT', 'Додано клієнта: Федоренко Сергій Борисович, тел: +380984632084', '2026-11-16 16:19:33'),
(377, 'Booking', 56, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 16:20:08'),
(378, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Орендований', '2026-11-16 16:20:08'),
(379, 'Booking', 56, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:09'),
(380, 'Room', 4, 'UPDATE', 'Номер 104: статус Орендований -> Вільний', '2026-11-16 16:20:09'),
(381, 'Invoice', 10, 'UPDATE', 'Квитанція Id=10: сума 3600.00 -> 3600.00, оплачено: 1', '2026-11-16 16:20:09'),
(382, 'Booking', 55, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 16:20:10'),
(383, 'Room', 4, 'UPDATE', 'Номер 104: статус Вільний -> Орендований', '2026-11-16 16:20:10'),
(384, 'Booking', 55, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:11'),
(385, 'Room', 4, 'UPDATE', 'Номер 104: статус Орендований -> Вільний', '2026-11-16 16:20:11'),
(386, 'Invoice', 9, 'UPDATE', 'Квитанція Id=9: сума 3600.00 -> 3600.00, оплачено: 1', '2026-11-16 16:20:11'),
(387, 'Booking', 53, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 16:20:12'),
(388, 'Room', 12, 'UPDATE', 'Номер 302: статус Вільний -> Орендований', '2026-11-16 16:20:12'),
(389, 'Booking', 53, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:12'),
(390, 'Room', 12, 'UPDATE', 'Номер 302: статус Орендований -> Вільний', '2026-11-16 16:20:12'),
(391, 'Invoice', 7, 'UPDATE', 'Квитанція Id=7: сума 15600.00 -> 15600.00, оплачено: 1', '2026-11-16 16:20:12'),
(392, 'Booking', 50, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:14'),
(393, 'Room', 2, 'UPDATE', 'Номер 102: статус Орендований -> Вільний', '2026-11-16 16:20:14'),
(394, 'Invoice', 4, 'UPDATE', 'Квитанція Id=4: сума 3600.00 -> 3600.00, оплачено: 1', '2026-11-16 16:20:14'),
(395, 'Booking', 3, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:15'),
(396, 'Room', 3, 'UPDATE', 'Номер 103: статус Орендований -> Вільний', '2026-11-16 16:20:15'),
(397, 'Invoice', 3, 'UPDATE', 'Квитанція Id=3: сума 2900.00 -> 2900.00, оплачено: 1', '2026-11-16 16:20:15'),
(398, 'Booking', 2, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:16'),
(399, 'Room', 1, 'UPDATE', 'Номер 101: статус Орендований -> Вільний', '2026-11-16 16:20:16'),
(400, 'Invoice', 2, 'UPDATE', 'Квитанція Id=2: сума 4200.00 -> 4200.00, оплачено: 1', '2026-11-16 16:20:16'),
(401, 'Booking', 1, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:20:17'),
(402, 'Room', 11, 'UPDATE', 'Номер 301: статус Орендований -> Вільний', '2026-11-16 16:20:17'),
(403, 'Invoice', 1, 'UPDATE', 'Квитанція Id=1: сума 10950.00 -> 10950.00, оплачено: 1', '2026-11-16 16:20:17'),
(404, 'Booking', 57, 'INSERT', 'Нове бронювання: клієнт Id=1, номер Id=1, статус: Заброньовано', '2026-11-16 16:48:11'),
(405, 'Invoice', 11, 'INSERT', 'Створено квитанцію для броні Id=57, сума: 3600.00', '2026-11-16 16:48:11'),
(406, 'Booking', 57, 'UPDATE', 'Статус змінено з Заброньовано на Заселено', '2026-11-16 16:49:51'),
(407, 'Room', 1, 'UPDATE', 'Номер 101: статус Вільний -> Орендований', '2026-11-16 16:49:51'),
(408, 'Booking', 57, 'UPDATE', 'Статус змінено з Заселено на Виселено', '2026-11-16 16:50:04'),
(409, 'Room', 1, 'UPDATE', 'Номер 101: статус Орендований -> Вільний', '2026-11-16 16:50:04'),
(410, 'Invoice', 11, 'UPDATE', 'Квитанція Id=11: сума 3600.00 -> 3600.00, оплачено: 1', '2026-11-16 16:50:04');

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `availablerooms`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `availablerooms` (
`RoomNumber` varchar(50)
,`Floor` tinyint(3) unsigned
);

-- --------------------------------------------------------

--
-- Структура таблицы `booking`
--

CREATE TABLE `booking` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `ClientId` smallint(5) UNSIGNED NOT NULL,
  `RoomId` smallint(5) UNSIGNED NOT NULL,
  `CheckInDate` datetime NOT NULL,
  `CheckOutDate` datetime NOT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `booking`
--

INSERT INTO `booking` (`Id`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`) VALUES
(1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', 'Виселено'),
(2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', 'Виселено'),
(3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', 'Виселено'),
(50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено'),
(51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Виселено'),
(52, 1, 4, '2026-12-01 14:00:00', '2026-12-03 12:00:00', 'Виселено'),
(53, 51, 12, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Виселено'),
(54, 51, 4, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Виселено'),
(55, 1, 4, '2026-11-22 14:00:00', '2026-11-25 12:00:00', 'Виселено'),
(56, 1, 4, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено'),
(57, 1, 1, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено');

--
-- Триггеры `booking`
--
DELIMITER $$
CREATE TRIGGER `booking_log_update` AFTER UPDATE ON `booking` FOR EACH ROW BEGIN
    INSERT INTO `Booking_Log` (`BookingId`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`, `ModifiedTime`)
    VALUES (OLD.Id, OLD.ClientId, OLD.RoomId, OLD.CheckInDate, OLD.CheckOutDate, OLD.Status, NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `check_room_before_booking` BEFORE INSERT ON `booking` FOR EACH ROW BEGIN
    DECLARE current_room_status VARCHAR(50);
    
    SELECT `Status` INTO current_room_status 
    FROM `Room` 
    WHERE `Id` = NEW.RoomId;
    
    IF current_room_status = 'Орендований' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Номер вже орендовано';
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_clone_booking_insert` AFTER INSERT ON `booking` FOR EACH ROW BEGIN
    INSERT INTO `Booking_clon` (`Id`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`)
    VALUES (NEW.Id, NEW.ClientId, NEW.RoomId, NEW.CheckInDate, NEW.CheckOutDate, NEW.Status);
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_create_invoice_after_booking` AFTER INSERT ON `booking` FOR EACH ROW BEGIN
    DECLARE room_price DECIMAL(10,2);
    DECLARE days_count INT;
    DECLARE initial_room_charge DECIMAL(10,2);

    SELECT `RoomCategory`.`BasePrice` INTO room_price
    FROM `Room`
    JOIN `RoomCategory` ON `Room`.`CategoryId` = `RoomCategory`.`Id`
    WHERE `Room`.`Id` = NEW.RoomId;

    SET days_count = GREATEST(DATEDIFF(NEW.CheckOutDate, NEW.CheckInDate), 1);
    SET initial_room_charge = room_price * days_count;

    INSERT INTO `Invoice` (`BookingId`, `RoomCharge`, `ServiceCharge`, `TotalAmount`, `IsPaid`)
    VALUES (NEW.Id, initial_room_charge, 0.00, initial_room_charge, FALSE);
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_booking_delete` AFTER DELETE ON `booking` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Booking', OLD.Id, 'DELETE', CONCAT('Видалено бронювання клієнта Id=', OLD.ClientId), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_booking_insert` AFTER INSERT ON `booking` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Booking', NEW.Id, 'INSERT', CONCAT('Нове бронювання: клієнт Id=', NEW.ClientId, ', номер Id=', NEW.RoomId, ', статус: ', NEW.Status), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_booking_update` AFTER UPDATE ON `booking` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Booking', NEW.Id, 'UPDATE', CONCAT('Статус змінено з ', OLD.Status, ' на ', NEW.Status), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_recalc_room_charge_after_booking_update` AFTER UPDATE ON `booking` FOR EACH ROW BEGIN
    DECLARE new_room_price DECIMAL(10,2);
    DECLARE new_days_count INT;
    DECLARE updated_room_charge DECIMAL(10,2);

    IF OLD.CheckInDate <> NEW.CheckInDate 
       OR OLD.CheckOutDate <> NEW.CheckOutDate 
       OR OLD.RoomId <> NEW.RoomId THEN

        SELECT `RoomCategory`.`BasePrice` INTO new_room_price
        FROM `Room`
        JOIN `RoomCategory` ON `Room`.`CategoryId` = `RoomCategory`.`Id`
        WHERE `Room`.`Id` = NEW.RoomId;

        SET new_days_count = GREATEST(DATEDIFF(NEW.CheckOutDate, NEW.CheckInDate), 1);
        SET updated_room_charge = new_room_price * new_days_count;

        UPDATE `Invoice`
        SET `RoomCharge` = updated_room_charge
        WHERE `BookingId` = NEW.Id;
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `update_status_room` AFTER UPDATE ON `booking` FOR EACH ROW BEGIN
    IF NEW.Status = 'Заселено' THEN
        UPDATE `Room` SET `Status` = 'Орендований' WHERE `Id` = NEW.RoomId;
    ELSEIF NEW.Status = 'Виселено' THEN
        UPDATE `Room` SET `Status` = 'Вільний' WHERE `Id` = NEW.RoomId;
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `booking_backup`
--

CREATE TABLE `booking_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `ClientId` smallint(5) UNSIGNED NOT NULL,
  `RoomId` smallint(5) UNSIGNED NOT NULL,
  `CheckInDate` datetime NOT NULL,
  `CheckOutDate` datetime NOT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `booking_backup`
--

INSERT INTO `booking_backup` (`Id`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`) VALUES
(1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', 'Виселено'),
(2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', 'Виселено'),
(3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', 'Виселено'),
(50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено'),
(51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Виселено'),
(52, 1, 4, '2026-12-01 14:00:00', '2026-12-03 12:00:00', 'Виселено'),
(53, 51, 12, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Виселено'),
(54, 51, 4, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Виселено'),
(55, 1, 4, '2026-11-22 14:00:00', '2026-11-25 12:00:00', 'Виселено'),
(56, 1, 4, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено'),
(57, 1, 1, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Виселено');

-- --------------------------------------------------------

--
-- Структура таблицы `booking_clon`
--

CREATE TABLE `booking_clon` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `ClientId` smallint(5) UNSIGNED NOT NULL,
  `RoomId` smallint(5) UNSIGNED NOT NULL,
  `CheckInDate` datetime NOT NULL,
  `CheckOutDate` datetime NOT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
PARTITION BY RANGE (`Id`)
(
PARTITION p0 VALUES LESS THAN (2000) ENGINE=InnoDB,
PARTITION p1 VALUES LESS THAN (4000) ENGINE=InnoDB,
PARTITION p2 VALUES LESS THAN (6000) ENGINE=InnoDB
);

--
-- Дамп данных таблицы `booking_clon`
--

INSERT INTO `booking_clon` (`Id`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`) VALUES
(1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', 'Заселено'),
(2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', 'Заселено'),
(3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', 'Заселено'),
(50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заселено'),
(51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Виселено'),
(52, 1, 4, '2026-12-01 14:00:00', '2026-12-03 12:00:00', 'Заброньовано'),
(53, 51, 12, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заброньовано'),
(54, 51, 4, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заброньовано'),
(55, 1, 4, '2026-11-22 14:00:00', '2026-11-25 12:00:00', 'Заброньовано'),
(56, 1, 4, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заброньовано'),
(57, 1, 1, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заброньовано');

-- --------------------------------------------------------

--
-- Структура таблицы `booking_log`
--

CREATE TABLE `booking_log` (
  `LogId` int(10) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED DEFAULT NULL,
  `ClientId` smallint(5) UNSIGNED DEFAULT NULL,
  `RoomId` smallint(5) UNSIGNED DEFAULT NULL,
  `CheckInDate` datetime DEFAULT NULL,
  `CheckOutDate` datetime DEFAULT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ModifiedTime` datetime DEFAULT NULL,
  `ModifierId` smallint(5) UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `booking_log`
--

INSERT INTO `booking_log` (`LogId`, `BookingId`, `ClientId`, `RoomId`, `CheckInDate`, `CheckOutDate`, `Status`, `ModifiedTime`, `ModifierId`) VALUES
(1, 50, 50, 2, '2026-11-20 14:00:00', '2026-11-22 12:00:00', 'Заброньовано', '2026-11-15 17:03:30', NULL),
(2, 50, 50, 2, '2026-11-20 14:00:00', '2026-11-22 12:00:00', 'Заселено', '2026-11-15 17:03:30', NULL),
(3, 51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Заброньовано', '2026-11-15 18:01:00', NULL),
(4, 51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Заселено', '2026-11-15 18:02:35', NULL),
(5, 1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', 'Заселено', '2026-11-15 21:46:36', NULL),
(6, 2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', 'Заселено', '2026-11-15 21:46:36', NULL),
(7, 3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', 'Заселено', '2026-11-15 21:46:36', NULL),
(8, 50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заселено', '2026-11-15 21:46:36', NULL),
(9, 51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'Виселено', '2026-11-15 21:46:36', NULL),
(10, 1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', '7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:49:14', NULL),
(11, 2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', '7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:49:14', NULL),
(12, 3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', '7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:49:14', NULL),
(13, 50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', '7K/kV9Z6ANE5SmIasyOYSaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:49:14', NULL),
(14, 51, 2, 4, '2026-12-01 14:00:00', '2026-12-04 12:00:00', 'mNoFMIKp8Z54U0OfPp4rCaFXKr4QGmJ9D3TAUti2jMg=', '2026-11-15 21:49:14', NULL),
(15, 52, 1, 4, '2026-12-01 14:00:00', '2026-12-03 12:00:00', 'Заброньовано', '2026-11-16 13:31:33', NULL),
(16, 52, 1, 4, '2026-12-01 14:00:00', '2026-12-03 12:00:00', 'Заселено', '2026-11-16 13:31:35', NULL),
(17, 54, 51, 4, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заброньовано', '2026-11-16 13:32:18', NULL),
(18, 54, 51, 4, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заселено', '2026-11-16 13:32:21', NULL),
(19, 56, 1, 4, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заброньовано', '2026-11-16 16:20:08', NULL),
(20, 56, 1, 4, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заселено', '2026-11-16 16:20:09', NULL),
(21, 55, 1, 4, '2026-11-22 14:00:00', '2026-11-25 12:00:00', 'Заброньовано', '2026-11-16 16:20:10', NULL),
(22, 55, 1, 4, '2026-11-22 14:00:00', '2026-11-25 12:00:00', 'Заселено', '2026-11-16 16:20:11', NULL),
(23, 53, 51, 12, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заброньовано', '2026-11-16 16:20:12', NULL),
(24, 53, 51, 12, '2026-11-23 14:00:00', '2026-11-29 12:00:00', 'Заселено', '2026-11-16 16:20:12', NULL),
(25, 50, 50, 2, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заселено', '2026-11-16 16:20:14', NULL),
(26, 3, 3, 3, '2026-10-11 14:00:00', '2026-10-13 12:00:00', 'Заселено', '2026-11-16 16:20:15', NULL),
(27, 2, 2, 1, '2026-10-12 15:00:00', '2026-10-15 12:00:00', 'Заселено', '2026-11-16 16:20:16', NULL),
(28, 1, 1, 11, '2026-10-10 14:00:00', '2026-10-14 12:00:00', 'Заселено', '2026-11-16 16:20:17', NULL),
(29, 57, 1, 1, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заброньовано', '2026-11-16 16:49:51', NULL),
(30, 57, 1, 1, '2026-11-20 14:00:00', '2026-11-23 12:00:00', 'Заселено', '2026-11-16 16:50:04', NULL);

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `checkedinguests`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `checkedinguests` (
`FullName` varchar(50)
,`RoomNumber` varchar(50)
);

-- --------------------------------------------------------

--
-- Структура таблицы `client`
--

CREATE TABLE `client` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `FullName` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Phone` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `PassportData` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Email` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `client`
--

INSERT INTO `client` (`Id`, `FullName`, `Phone`, `PassportData`, `Email`) VALUES
(1, 'Захаренко Дмитро Іванович', '+380501234567', 'АА123456', 'zakharenko@gmail.com'),
(2, 'Коваленко Олена Петрівна', '+380679876543', 'ВВ654321', 'kovalenko@ukr.net'),
(3, 'Мельник Іван Сергійович', '+380931112233', 'КС987654', 'melnyk@gmail.com'),
(50, 'Тестовий Клієнт Андрій', '+380509998877', 'ТТ112233', 'test@ukr.net'),
(51, 'Коломийчук Олександр Ігорович', '+380786453211', 'АА000000', 'клієнт@millennium.ua'),
(52, 'Федоренко Сергій Борисович', '+380984632084', 'AA357936', 'fed@gmail.com');

--
-- Триггеры `client`
--
DELIMITER $$
CREATE TRIGGER `trg_clone_client_insert` AFTER INSERT ON `client` FOR EACH ROW BEGIN
    INSERT INTO `Client_clon` (`Id`, `FullName`, `Phone`, `PassportData`, `Email`)
    VALUES (NEW.Id, NEW.FullName, NEW.Phone, NEW.PassportData, NEW.Email);
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_client_delete` AFTER DELETE ON `client` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Client', OLD.Id, 'DELETE', CONCAT('Видалено клієнта: ', OLD.FullName), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_client_insert` AFTER INSERT ON `client` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Client', NEW.Id, 'INSERT', CONCAT('Додано клієнта: ', NEW.FullName, ', тел: ', NEW.Phone), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_client_update` AFTER UPDATE ON `client` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Client', NEW.Id, 'UPDATE', CONCAT('Оновлено дані клієнта: ', NEW.FullName, ', тел: ', OLD.Phone, ' -> ', NEW.Phone), NOW());
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `clientdata`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `clientdata` (
`FullName` varchar(50)
,`CheckInDate` datetime
,`CheckOutDate` datetime
);

-- --------------------------------------------------------

--
-- Структура таблицы `client_backup`
--

CREATE TABLE `client_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `FullName` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Phone` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `PassportData` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Email` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `client_backup`
--

INSERT INTO `client_backup` (`Id`, `FullName`, `Phone`, `PassportData`, `Email`) VALUES
(1, 'Захаренко Дмитро Іванович', '+380501234567', 'АА123456', 'zakharenko@gmail.com'),
(2, 'Коваленко Олена Петрівна', '+380679876543', 'ВВ654321', 'kovalenko@ukr.net'),
(3, 'Мельник Іван Сергійович', '+380931112233', 'КС987654', 'melnyk@gmail.com'),
(50, 'Тестовий Клієнт Андрій', '+380509998877', 'ТТ112233', 'test@ukr.net'),
(51, 'Коломийчук Олександр Ігорович', '+380786453211', 'АА000000', 'клієнт@millennium.ua'),
(52, 'Федоренко Сергій Борисович', '+380984632084', 'AA357936', 'fed@gmail.com');

-- --------------------------------------------------------

--
-- Структура таблицы `client_clon`
--

CREATE TABLE `client_clon` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `FullName` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Phone` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `PassportData` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Email` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
PARTITION BY RANGE (`Id`)
(
PARTITION p0 VALUES LESS THAN (2000) ENGINE=InnoDB,
PARTITION p1 VALUES LESS THAN (4000) ENGINE=InnoDB,
PARTITION p2 VALUES LESS THAN (6000) ENGINE=InnoDB
);

--
-- Дамп данных таблицы `client_clon`
--

INSERT INTO `client_clon` (`Id`, `FullName`, `Phone`, `PassportData`, `Email`) VALUES
(1, 'Захаренко Дмитро Іванович', '+380501234567', 'АА123456', 'zakharenko@gmail.com'),
(2, 'Коваленко Олена Петрівна', '+380679876543', 'ВВ654321', 'kovalenko@ukr.net'),
(3, 'Мельник Іван Сергійович', '+380931112233', 'КС987654', 'melnyk@gmail.com'),
(50, 'Тестовий Клієнт Андрій', '+380509998877', 'ТТ112233', 'test@ukr.net'),
(51, 'Коломийчук Олександр Ігорович', '+380786453211', 'АА000000', 'клієнт@millennium.ua'),
(52, 'Федоренко Сергій Борисович', '+380984632084', 'AA357936', 'fed@gmail.com');

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `daysofstay`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `daysofstay` (
`FullName` varchar(50)
,`DaysCount` int(7)
);

-- --------------------------------------------------------

--
-- Структура таблицы `invoice`
--

CREATE TABLE `invoice` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED NOT NULL,
  `RoomCharge` decimal(10,2) NOT NULL,
  `ServiceCharge` decimal(10,2) NOT NULL,
  `TotalAmount` decimal(10,2) NOT NULL,
  `IsPaid` tinyint(1) NOT NULL DEFAULT '0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `invoice`
--

INSERT INTO `invoice` (`Id`, `BookingId`, `RoomCharge`, `ServiceCharge`, `TotalAmount`, `IsPaid`) VALUES
(1, 1, '10000.00', '950.00', '10950.00', 1),
(2, 2, '3600.00', '600.00', '4200.00', 1),
(3, 3, '2400.00', '500.00', '2900.00', 1),
(4, 50, '3600.00', '0.00', '3600.00', 1),
(5, 51, '3600.00', '700.00', '4300.00', 1),
(6, 52, '2400.00', '0.00', '2400.00', 1),
(7, 53, '15000.00', '600.00', '15600.00', 1),
(8, 54, '7200.00', '0.00', '7200.00', 1),
(9, 55, '3600.00', '0.00', '3600.00', 1),
(10, 56, '3600.00', '0.00', '3600.00', 1),
(11, 57, '3600.00', '0.00', '3600.00', 1);

--
-- Триггеры `invoice`
--
DELIMITER $$
CREATE TRIGGER `trg_log_invoice_delete` AFTER DELETE ON `invoice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Invoice', OLD.Id, 'DELETE', CONCAT('Видалено квитанцію Id=', OLD.Id, ' на суму ', OLD.TotalAmount), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_invoice_insert` AFTER INSERT ON `invoice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Invoice', NEW.Id, 'INSERT', CONCAT('Створено квитанцію для броні Id=', NEW.BookingId, ', сума: ', NEW.TotalAmount), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_invoice_update` AFTER UPDATE ON `invoice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Invoice', NEW.Id, 'UPDATE', CONCAT('Квитанція Id=', NEW.Id, ': сума ', OLD.TotalAmount, ' -> ', NEW.TotalAmount, ', оплачено: ', NEW.IsPaid), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `update_amount2` BEFORE UPDATE ON `invoice` FOR EACH ROW BEGIN
    SET NEW.TotalAmount = NEW.RoomCharge + NEW.ServiceCharge;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `invoice_backup`
--

CREATE TABLE `invoice_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED NOT NULL,
  `RoomCharge` decimal(10,2) NOT NULL,
  `ServiceCharge` decimal(10,2) NOT NULL,
  `TotalAmount` decimal(10,2) NOT NULL,
  `IsPaid` tinyint(1) NOT NULL DEFAULT '0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `invoice_backup`
--

INSERT INTO `invoice_backup` (`Id`, `BookingId`, `RoomCharge`, `ServiceCharge`, `TotalAmount`, `IsPaid`) VALUES
(1, 1, '10000.00', '950.00', '10950.00', 1),
(2, 2, '3600.00', '600.00', '4200.00', 1),
(3, 3, '2400.00', '500.00', '2900.00', 1),
(4, 50, '3600.00', '0.00', '3600.00', 1),
(5, 51, '3600.00', '700.00', '4300.00', 1),
(6, 52, '2400.00', '0.00', '2400.00', 1),
(7, 53, '15000.00', '600.00', '15600.00', 1),
(8, 54, '7200.00', '0.00', '7200.00', 1),
(9, 55, '3600.00', '0.00', '3600.00', 1),
(10, 56, '3600.00', '0.00', '3600.00', 1),
(11, 57, '3600.00', '0.00', '3600.00', 1);

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `paymentamounts`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `paymentamounts` (
`FullName` varchar(50)
,`TotalAmount` decimal(10,2)
,`RoomCharge` decimal(10,2)
,`ServiceCharge` decimal(10,2)
);

-- --------------------------------------------------------

--
-- Структура таблицы `providedservice`
--

CREATE TABLE `providedservice` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED NOT NULL,
  `ServiceId` smallint(5) UNSIGNED NOT NULL,
  `Quantity` tinyint(3) UNSIGNED NOT NULL,
  `ProvidedAt` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `providedservice`
--

INSERT INTO `providedservice` (`Id`, `BookingId`, `ServiceId`, `Quantity`, `ProvidedAt`) VALUES
(1, 1, 1, 2, '2026-10-11 08:30:00'),
(2, 1, 4, 1, '2026-10-12 11:00:00'),
(3, 2, 5, 1, '2026-10-12 14:30:00'),
(4, 3, 2, 1, '2026-10-12 13:00:00'),
(5, 51, 1, 2, '2026-11-15 18:01:55'),
(6, 53, 5, 1, '2026-11-16 13:27:44');

--
-- Триггеры `providedservice`
--
DELIMITER $$
CREATE TRIGGER `trg_clone_providedservice_insert` AFTER INSERT ON `providedservice` FOR EACH ROW BEGIN
    INSERT INTO `ProvidedService_clon` (`Id`, `BookingId`, `ServiceId`, `Quantity`, `ProvidedAt`)
    VALUES (NEW.Id, NEW.BookingId, NEW.ServiceId, NEW.Quantity, NEW.ProvidedAt);
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_providedservice_delete` AFTER DELETE ON `providedservice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('ProvidedService', OLD.Id, 'DELETE', CONCAT('Скасовано надану послугу Id=', OLD.ServiceId, ' для броні Id=', OLD.BookingId), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_providedservice_insert` AFTER INSERT ON `providedservice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('ProvidedService', NEW.Id, 'INSERT', CONCAT('Надано послугу Id=', NEW.ServiceId, ' для броні Id=', NEW.BookingId, ', к-сть: ', NEW.Quantity), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_providedservice_update` AFTER UPDATE ON `providedservice` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('ProvidedService', NEW.Id, 'UPDATE', CONCAT('Оновлено послугу Id=', NEW.ServiceId, ': к-сть ', OLD.Quantity, ' -> ', NEW.Quantity), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `update_amount` AFTER INSERT ON `providedservice` FOR EACH ROW BEGIN
    DECLARE s_price DECIMAL(10,2);
    SELECT Price INTO s_price FROM Service WHERE Id = NEW.ServiceId;
    
    UPDATE Invoice 
    SET ServiceCharge = ServiceCharge + (s_price * NEW.Quantity),
        TotalAmount = RoomCharge + ServiceCharge
    WHERE BookingId = NEW.BookingId;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `providedservice_backup`
--

CREATE TABLE `providedservice_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED NOT NULL,
  `ServiceId` smallint(5) UNSIGNED NOT NULL,
  `Quantity` tinyint(3) UNSIGNED NOT NULL,
  `ProvidedAt` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `providedservice_backup`
--

INSERT INTO `providedservice_backup` (`Id`, `BookingId`, `ServiceId`, `Quantity`, `ProvidedAt`) VALUES
(1, 1, 1, 2, '2026-10-11 08:30:00'),
(2, 1, 4, 1, '2026-10-12 11:00:00'),
(3, 2, 5, 1, '2026-10-12 14:30:00'),
(4, 3, 2, 1, '2026-10-12 13:00:00'),
(5, 51, 1, 2, '2026-11-15 18:01:55'),
(6, 53, 5, 1, '2026-11-16 13:27:44');

-- --------------------------------------------------------

--
-- Структура таблицы `providedservice_clon`
--

CREATE TABLE `providedservice_clon` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `BookingId` smallint(5) UNSIGNED NOT NULL,
  `ServiceId` smallint(5) UNSIGNED NOT NULL,
  `Quantity` tinyint(3) UNSIGNED NOT NULL,
  `ProvidedAt` datetime NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
PARTITION BY RANGE (`Id`)
(
PARTITION p0 VALUES LESS THAN (4000) ENGINE=InnoDB,
PARTITION p1 VALUES LESS THAN (8000) ENGINE=InnoDB,
PARTITION p2 VALUES LESS THAN (12000) ENGINE=InnoDB
);

--
-- Дамп данных таблицы `providedservice_clon`
--

INSERT INTO `providedservice_clon` (`Id`, `BookingId`, `ServiceId`, `Quantity`, `ProvidedAt`) VALUES
(1, 1, 1, 2, '2026-10-11 08:30:00'),
(2, 1, 4, 1, '2026-10-12 11:00:00'),
(3, 2, 5, 1, '2026-10-12 14:30:00'),
(4, 3, 2, 1, '2026-10-12 13:00:00'),
(5, 51, 1, 2, '2026-11-15 18:01:55'),
(6, 53, 5, 1, '2026-11-16 13:27:44');

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `rentedrooms`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `rentedrooms` (
`RoomNumber` varchar(50)
,`Floor` tinyint(3) unsigned
);

-- --------------------------------------------------------

--
-- Структура таблицы `room`
--

CREATE TABLE `room` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `CategoryId` smallint(5) UNSIGNED NOT NULL,
  `RoomNumber` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Floor` tinyint(3) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `room`
--

INSERT INTO `room` (`Id`, `CategoryId`, `RoomNumber`, `Status`, `Floor`) VALUES
(1, 1, '101', 'Вільний', 1),
(2, 1, '102', 'Вільний', 1),
(3, 1, '103', 'Вільний', 1),
(4, 1, '104', 'Вільний', 1),
(5, 1, '105', 'Вільний', 1),
(6, 2, '201', 'Вільний', 2),
(7, 2, '202', 'Вільний', 2),
(8, 2, '203', 'Вільний', 2),
(9, 2, '204', 'Вільний', 2),
(10, 2, '205', 'Вільний', 2),
(11, 3, '301', 'Вільний', 3),
(12, 3, '302', 'Вільний', 3),
(13, 3, '303', 'Вільний', 3),
(14, 4, '304', 'Вільний', 3),
(15, 4, '305', 'Вільний', 3);

--
-- Триггеры `room`
--
DELIMITER $$
CREATE TRIGGER `trg_log_room_delete` AFTER DELETE ON `room` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Room', OLD.Id, 'DELETE', CONCAT('Видалено номер: ', OLD.RoomNumber), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_room_insert` AFTER INSERT ON `room` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Room', NEW.Id, 'INSERT', CONCAT('Додано номер: ', NEW.RoomNumber, ', поверх: ', NEW.Floor), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_room_update` AFTER UPDATE ON `room` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Room', NEW.Id, 'UPDATE', CONCAT('Номер ', NEW.RoomNumber, ': статус ', OLD.Status, ' -> ', NEW.Status), NOW());
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `roomcategory`
--

CREATE TABLE `roomcategory` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `Capacity` smallint(6) NOT NULL,
  `Description` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `BasePrice` smallint(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Дамп данных таблицы `roomcategory`
--

INSERT INTO `roomcategory` (`Id`, `Capacity`, `Description`, `BasePrice`) VALUES
(1, 2, 'Стандарт двомісний', 1200),
(2, 4, 'Стандарт чотиримісний', 1800),
(3, 2, 'Люкс двомісний', 2500),
(4, 4, 'Люкс чотиримісний', 4000);

--
-- Триггеры `roomcategory`
--
DELIMITER $$
CREATE TRIGGER `trg_log_roomcategory_delete` AFTER DELETE ON `roomcategory` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('RoomCategory', OLD.Id, 'DELETE', CONCAT('Видалено категорію: ', OLD.Description), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_roomcategory_insert` AFTER INSERT ON `roomcategory` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('RoomCategory', NEW.Id, 'INSERT', CONCAT('Додано категорію: ', NEW.Description, ', ціна: ', NEW.BasePrice), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_roomcategory_update` AFTER UPDATE ON `roomcategory` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('RoomCategory', NEW.Id, 'UPDATE', CONCAT('Категорія ', NEW.Description, ': ціна ', OLD.BasePrice, ' -> ', NEW.BasePrice), NOW());
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `roomcategory_backup`
--

CREATE TABLE `roomcategory_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `Capacity` smallint(6) NOT NULL,
  `Description` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `BasePrice` smallint(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Дамп данных таблицы `roomcategory_backup`
--

INSERT INTO `roomcategory_backup` (`Id`, `Capacity`, `Description`, `BasePrice`) VALUES
(1, 2, 'Стандарт двомісний', 1200),
(2, 4, 'Стандарт чотиримісний', 1800),
(3, 2, 'Люкс двомісний', 2500),
(4, 4, 'Люкс чотиримісний', 4000);

-- --------------------------------------------------------

--
-- Структура таблицы `room_backup`
--

CREATE TABLE `room_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `CategoryId` smallint(5) UNSIGNED NOT NULL,
  `RoomNumber` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Status` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Floor` tinyint(3) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `room_backup`
--

INSERT INTO `room_backup` (`Id`, `CategoryId`, `RoomNumber`, `Status`, `Floor`) VALUES
(1, 1, '101', 'Вільний', 1),
(2, 1, '102', 'Вільний', 1),
(3, 1, '103', 'Вільний', 1),
(4, 1, '104', 'Вільний', 1),
(5, 1, '105', 'Вільний', 1),
(6, 2, '201', 'Вільний', 2),
(7, 2, '202', 'Вільний', 2),
(8, 2, '203', 'Вільний', 2),
(9, 2, '204', 'Вільний', 2),
(10, 2, '205', 'Вільний', 2),
(11, 3, '301', 'Вільний', 3),
(12, 3, '302', 'Вільний', 3),
(13, 3, '303', 'Вільний', 3),
(14, 4, '304', 'Вільний', 3),
(15, 4, '305', 'Вільний', 3);

-- --------------------------------------------------------

--
-- Структура таблицы `service`
--

CREATE TABLE `service` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `Name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Description` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Price` smallint(5) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `service`
--

INSERT INTO `service` (`Id`, `Name`, `Description`, `Price`) VALUES
(1, 'Сніданок', 'Сніданок з доставкою у номер або в ресторані', 350),
(2, 'Обід', 'Комплексний обід від шеф-кухаря', 500),
(3, 'Вечеря', 'Вечеря в ресторані готелю або в номері', 550),
(4, 'Прання та прасування', 'Догляд за одягом протягом доби', 250),
(5, 'Трансфер', 'Зустріч та доставка з вокзалу чи аеропорту', 600),
(6, 'Позапланове прибирання', 'Додаткове прибирання номера на вимогу', 300),
(7, 'Екскурсія від готелю', 'Оглядова екскурсія містом з гідом', 800);

--
-- Триггеры `service`
--
DELIMITER $$
CREATE TRIGGER `trg_log_service_delete` AFTER DELETE ON `service` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Service', OLD.Id, 'DELETE', CONCAT('Видалено послугу: ', OLD.Name), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_service_insert` AFTER INSERT ON `service` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Service', NEW.Id, 'INSERT', CONCAT('Додано послугу: ', NEW.Name, ', ціна: ', NEW.Price), NOW());
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_log_service_update` AFTER UPDATE ON `service` FOR EACH ROW BEGIN
    INSERT INTO `AllTables_Log` (`TableName`, `RecordId`, `ActionType`, `ChangeDetails`, `ModifiedTime`)
    VALUES ('Service', NEW.Id, 'UPDATE', CONCAT('Послуга ', NEW.Name, ': ціна ', OLD.Price, ' -> ', NEW.Price), NOW());
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `service_backup`
--

CREATE TABLE `service_backup` (
  `Id` smallint(5) UNSIGNED NOT NULL,
  `Name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Description` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `Price` smallint(5) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `service_backup`
--

INSERT INTO `service_backup` (`Id`, `Name`, `Description`, `Price`) VALUES
(1, 'Сніданок', 'Сніданок з доставкою у номер або в ресторані', 350),
(2, 'Обід', 'Комплексний обід від шеф-кухаря', 500),
(3, 'Вечеря', 'Вечеря в ресторані готелю або в номері', 550),
(4, 'Прання та прасування', 'Догляд за одягом протягом доби', 250),
(5, 'Трансфер', 'Зустріч та доставка з вокзалу чи аеропорту', 600),
(6, 'Позапланове прибирання', 'Додаткове прибирання номера на вимогу', 300),
(7, 'Екскурсія від готелю', 'Оглядова екскурсія містом з гідом', 800);

-- --------------------------------------------------------

--
-- Структура для представления `additionalservicesforclients`
--
DROP TABLE IF EXISTS `additionalservicesforclients`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `additionalservicesforclients`  AS  select `client`.`FullName` AS `FullName`,`room`.`RoomNumber` AS `RoomNumber`,`service`.`Name` AS `Name` from ((((`client` join `room`) join `booking`) join `providedservice`) join `service`) where ((`booking`.`ClientId` = `client`.`Id`) and (`booking`.`RoomId` = `room`.`Id`) and (`booking`.`Status` = 'Заселено') and (`providedservice`.`BookingId` = `booking`.`Id`) and (`providedservice`.`ServiceId` = `service`.`Id`)) ;

-- --------------------------------------------------------

--
-- Структура для представления `availablerooms`
--
DROP TABLE IF EXISTS `availablerooms`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `availablerooms`  AS  select `room`.`RoomNumber` AS `RoomNumber`,`room`.`Floor` AS `Floor` from `room` where (`room`.`Status` = 'Вільний') ;

-- --------------------------------------------------------

--
-- Структура для представления `checkedinguests`
--
DROP TABLE IF EXISTS `checkedinguests`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `checkedinguests`  AS  select `client`.`FullName` AS `FullName`,`room`.`RoomNumber` AS `RoomNumber` from ((`client` join `room`) join `booking`) where ((`booking`.`ClientId` = `client`.`Id`) and (`booking`.`RoomId` = `room`.`Id`) and (`booking`.`Status` = 'Заселено')) ;

-- --------------------------------------------------------

--
-- Структура для представления `clientdata`
--
DROP TABLE IF EXISTS `clientdata`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `clientdata`  AS  select `client`.`FullName` AS `FullName`,`booking`.`CheckInDate` AS `CheckInDate`,`booking`.`CheckOutDate` AS `CheckOutDate` from (`client` join `booking`) where ((`booking`.`ClientId` = `client`.`Id`) and (`client`.`FullName` = 'Захаренко Дмитро Іванович')) ;

-- --------------------------------------------------------

--
-- Структура для представления `daysofstay`
--
DROP TABLE IF EXISTS `daysofstay`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `daysofstay`  AS  select `client`.`FullName` AS `FullName`,(to_days(`booking`.`CheckOutDate`) - to_days(`booking`.`CheckInDate`)) AS `DaysCount` from (`client` join `booking`) where ((`booking`.`ClientId` = `client`.`Id`) and (`client`.`FullName` = 'Захаренко Дмитро Іванович')) ;

-- --------------------------------------------------------

--
-- Структура для представления `paymentamounts`
--
DROP TABLE IF EXISTS `paymentamounts`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `paymentamounts`  AS  select `client`.`FullName` AS `FullName`,`invoice`.`TotalAmount` AS `TotalAmount`,`invoice`.`RoomCharge` AS `RoomCharge`,`invoice`.`ServiceCharge` AS `ServiceCharge` from ((`client` join `booking`) join `invoice`) where ((`booking`.`ClientId` = `client`.`Id`) and (`invoice`.`BookingId` = `booking`.`Id`) and (`client`.`FullName` = 'Захаренко Дмитро Іванович')) ;

-- --------------------------------------------------------

--
-- Структура для представления `rentedrooms`
--
DROP TABLE IF EXISTS `rentedrooms`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `rentedrooms`  AS  select `room`.`RoomNumber` AS `RoomNumber`,`room`.`Floor` AS `Floor` from `room` where (`room`.`Status` = 'Орендований') ;

--
-- Индексы сохранённых таблиц
--

--
-- Индексы таблицы `alltables_log`
--
ALTER TABLE `alltables_log`
  ADD PRIMARY KEY (`LogId`);

--
-- Индексы таблицы `booking`
--
ALTER TABLE `booking`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_booking_client` (`ClientId`),
  ADD KEY `fk_booking_room` (`RoomId`),
  ADD KEY `idx_booking_status` (`Status`),
  ADD KEY `idx_booking_checkin` (`CheckInDate`);

--
-- Индексы таблицы `booking_backup`
--
ALTER TABLE `booking_backup`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_booking_client` (`ClientId`),
  ADD KEY `fk_booking_room` (`RoomId`),
  ADD KEY `idx_booking_status` (`Status`),
  ADD KEY `idx_booking_checkin` (`CheckInDate`);

--
-- Индексы таблицы `booking_clon`
--
ALTER TABLE `booking_clon`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `booking_log`
--
ALTER TABLE `booking_log`
  ADD PRIMARY KEY (`LogId`),
  ADD KEY `fk_booking_log_booking` (`BookingId`);

--
-- Индексы таблицы `client`
--
ALTER TABLE `client`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `idx_client_fullname` (`FullName`);

--
-- Индексы таблицы `client_backup`
--
ALTER TABLE `client_backup`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `idx_client_fullname` (`FullName`);

--
-- Индексы таблицы `client_clon`
--
ALTER TABLE `client_clon`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `invoice`
--
ALTER TABLE `invoice`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_invoice_booking` (`BookingId`),
  ADD KEY `idx_invoice_ispaid` (`IsPaid`);

--
-- Индексы таблицы `invoice_backup`
--
ALTER TABLE `invoice_backup`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_invoice_booking` (`BookingId`),
  ADD KEY `idx_invoice_ispaid` (`IsPaid`);

--
-- Индексы таблицы `providedservice`
--
ALTER TABLE `providedservice`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_provided_booking` (`BookingId`),
  ADD KEY `fk_provided_service` (`ServiceId`);

--
-- Индексы таблицы `providedservice_backup`
--
ALTER TABLE `providedservice_backup`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_provided_booking` (`BookingId`),
  ADD KEY `fk_provided_service` (`ServiceId`);

--
-- Индексы таблицы `providedservice_clon`
--
ALTER TABLE `providedservice_clon`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `room`
--
ALTER TABLE `room`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_room_category` (`CategoryId`),
  ADD KEY `idx_room_status` (`Status`);

--
-- Индексы таблицы `roomcategory`
--
ALTER TABLE `roomcategory`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `roomcategory_backup`
--
ALTER TABLE `roomcategory_backup`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `room_backup`
--
ALTER TABLE `room_backup`
  ADD PRIMARY KEY (`Id`),
  ADD KEY `fk_room_category` (`CategoryId`),
  ADD KEY `idx_room_status` (`Status`);

--
-- Индексы таблицы `service`
--
ALTER TABLE `service`
  ADD PRIMARY KEY (`Id`);

--
-- Индексы таблицы `service_backup`
--
ALTER TABLE `service_backup`
  ADD PRIMARY KEY (`Id`);

--
-- AUTO_INCREMENT для сохранённых таблиц
--

--
-- AUTO_INCREMENT для таблицы `alltables_log`
--
ALTER TABLE `alltables_log`
  MODIFY `LogId` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=411;

--
-- AUTO_INCREMENT для таблицы `booking`
--
ALTER TABLE `booking`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=58;

--
-- AUTO_INCREMENT для таблицы `booking_backup`
--
ALTER TABLE `booking_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=58;

--
-- AUTO_INCREMENT для таблицы `booking_log`
--
ALTER TABLE `booking_log`
  MODIFY `LogId` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT для таблицы `client`
--
ALTER TABLE `client`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;

--
-- AUTO_INCREMENT для таблицы `client_backup`
--
ALTER TABLE `client_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;

--
-- AUTO_INCREMENT для таблицы `invoice`
--
ALTER TABLE `invoice`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT для таблицы `invoice_backup`
--
ALTER TABLE `invoice_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT для таблицы `providedservice`
--
ALTER TABLE `providedservice`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT для таблицы `providedservice_backup`
--
ALTER TABLE `providedservice_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT для таблицы `room`
--
ALTER TABLE `room`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT для таблицы `roomcategory`
--
ALTER TABLE `roomcategory`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT для таблицы `roomcategory_backup`
--
ALTER TABLE `roomcategory_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT для таблицы `room_backup`
--
ALTER TABLE `room_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT для таблицы `service`
--
ALTER TABLE `service`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT для таблицы `service_backup`
--
ALTER TABLE `service_backup`
  MODIFY `Id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- Ограничения внешнего ключа сохраненных таблиц
--

--
-- Ограничения внешнего ключа таблицы `booking`
--
ALTER TABLE `booking`
  ADD CONSTRAINT `fk_booking_client` FOREIGN KEY (`ClientId`) REFERENCES `client` (`Id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_booking_room` FOREIGN KEY (`RoomId`) REFERENCES `room` (`Id`) ON DELETE RESTRICT ON UPDATE CASCADE;

--
-- Ограничения внешнего ключа таблицы `booking_log`
--
ALTER TABLE `booking_log`
  ADD CONSTRAINT `fk_booking_log_booking` FOREIGN KEY (`BookingId`) REFERENCES `booking` (`Id`);

--
-- Ограничения внешнего ключа таблицы `invoice`
--
ALTER TABLE `invoice`
  ADD CONSTRAINT `fk_invoice_booking` FOREIGN KEY (`BookingId`) REFERENCES `booking` (`Id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Ограничения внешнего ключа таблицы `providedservice`
--
ALTER TABLE `providedservice`
  ADD CONSTRAINT `fk_provided_booking` FOREIGN KEY (`BookingId`) REFERENCES `booking` (`Id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_provided_service` FOREIGN KEY (`ServiceId`) REFERENCES `service` (`Id`) ON DELETE RESTRICT ON UPDATE CASCADE;

--
-- Ограничения внешнего ключа таблицы `room`
--
ALTER TABLE `room`
  ADD CONSTRAINT `fk_room_category` FOREIGN KEY (`CategoryId`) REFERENCES `roomcategory` (`Id`) ON DELETE RESTRICT ON UPDATE CASCADE;

DELIMITER $$
--
-- События
--
CREATE DEFINER=`root`@`localhost` EVENT `ev_daily_hotel_backup` ON SCHEDULE EVERY 1 DAY STARTS '2026-11-15 22:26:01' ON COMPLETION NOT PRESERVE ENABLE DO CALL `BackupHotelDatabase`()$$

DELIMITER ;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
