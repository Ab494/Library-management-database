-- Active: 1754745385817@@127.0.0.1@3306@library_db
-- library_db.sql
-- Library Management Database
-- Created: 2025-09-24

-- 1) Create database (change charset/collation as needed)
CREATE DATABASE IF NOT EXISTS library_db
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_general_ci;
USE library_db;
-- 2) Tables

-- Staff (library employees)
CREATE TABLE staff (
  staff_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  phone VARCHAR(20),
  role VARCHAR(50) NOT NULL,        -- e.g., Librarian, Assistant
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Members (people who borrow books)
CREATE TABLE members (
  member_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE,
  phone VARCHAR(20),
  address TEXT,
  membership_start DATE NOT NULL DEFAULT (CURRENT_DATE),
  membership_status ENUM('ACTIVE','SUSPENDED','EXPIRED') DEFAULT 'ACTIVE'
);


-- Authors
CREATE TABLE authors (
  author_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(255) NOT NULL,
  biography TEXT,
  date_of_birth DATE,
  UNIQUE KEY uq_author_name (full_name)
);

-- Categories (genres)
CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(255)
);


-- Books
CREATE TABLE books (
  book_id INT AUTO_INCREMENT PRIMARY KEY,
  isbn VARCHAR(20) UNIQUE,                 -- optional ISBN
  title VARCHAR(255) NOT NULL,
  publisher VARCHAR(255),
  published_year YEAR,
  total_copies INT NOT NULL DEFAULT 1,     -- total copies owned
  available_copies INT NOT NULL DEFAULT 1, -- current available
  shelf_location VARCHAR(50),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Many-to-many: books <-> authors
CREATE TABLE book_authors (
  book_id INT NOT NULL,
  author_id INT NOT NULL,
  author_order INT DEFAULT 1, -- allow ordering multiple authors
  PRIMARY KEY (book_id, author_id),
  FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (author_id) REFERENCES authors(author_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Many-to-many: books <-> categories (a book can be in multiple categories)
CREATE TABLE book_categories (
  book_id INT NOT NULL,
  category_id INT NOT NULL,
  PRIMARY KEY (book_id, category_id),
  FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- One-to-many: members -> loans (a member can have many loans)
-- Loans table records checkouts and returns
CREATE TABLE loans (
  loan_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  member_id INT NOT NULL,
  staff_id INT, -- staff who issued the loan (nullable if self-service)
  loan_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  due_date DATE NOT NULL,
  return_date DATE,
  status ENUM('BORROWED','RETURNED','OVERDUE','LOST') NOT NULL DEFAULT 'BORROWED',
  fine_amount DECIMAL(8,2) DEFAULT 0.00,
  CONSTRAINT fk_loans_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_loans_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_loans_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- Reservations (a member can reserve a book if none are available)
CREATE TABLE reservations (
  reservation_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  member_id INT NOT NULL,
  reserved_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME,
  status ENUM('PENDING','FULFILLED','CANCELLED','EXPIRED') DEFAULT 'PENDING',
  CONSTRAINT fk_res_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_res_member FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Audit: track inventory adjustments (e.g., when copies are added/removed)
CREATE TABLE inventory_audit (
  audit_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  changed_by_staff INT,
  change_delta INT NOT NULL, -- e.g., +1, -1
  reason VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_inv_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  CONSTRAINT fk_inv_staff FOREIGN KEY (changed_by_staff) REFERENCES staff(staff_id) ON DELETE SET NULL
);


-- 3) Useful indexes (for faster lookups)
CREATE INDEX idx_books_title ON books(title);
CREATE INDEX idx_members_name ON members(last_name, first_name);
CREATE INDEX idx_loans_member_status ON loans(member_id, status);

-- 4 Sample data (optional — remove if you want an empty DB)
INSERT INTO staff (first_name,last_name,email,phone,role)
VALUES ('Alice','Mwangi','alice.mwangi@library.example','+254700000001','Librarian'),
       ('John','Otieno','john.otieno@library.example','+254700000002','Assistant');

INSERT INTO members (first_name,last_name,email,phone,address)
VALUES ('Evans','Cheruiyot','evans@example.com','+254700000010','Nairobi, Kenya'),
       ('Grace','Njeri','grace@example.com','+254700000011','Nakuru, Kenya');

INSERT INTO authors (full_name,date_of_birth)
VALUES ('Chinua Achebe','1930-11-16'),
       ('Ngugi wa Thiong''o','1938-01-05'),
       ('J.K. Rowling','1965-07-31');

INSERT INTO categories (name,description)
VALUES ('Fiction','Fictional works'),
       ('History','Historical books'),
       ('Children','Children literature');

INSERT INTO books (isbn,title,publisher,published_year,total_copies,available_copies,shelf_location)
VALUES ('9780143105985','Things Fall Apart','Penguin',1958,3,3,'F1-01'),
       ('9780062315007','Petals of Blood','Heinemann',1977,2,2,'F1-02'),
       ('9780747532743','Harry Potter and the Philosopher''s Stone','Bloomsbury',1997,5,5,'C2-03');

INSERT INTO book_authors (book_id,author_id,author_order)
VALUES (1,1,1), (2,2,1), (3,3,1);

INSERT INTO book_categories (book_id,category_id)
VALUES (1,1), (2,1), (2,2), (3,1), (3,3);

-- Example loan (Evans borrows "Things Fall Apart")
INSERT INTO loans (book_id,member_id,staff_id,loan_date,due_date,status)
VALUES (1,1,1,CURRENT_TIMESTAMP, DATE_ADD(CURRENT_DATE, INTERVAL 14 DAY), 'BORROWED');

-- 5) Helpful views (optional)
CREATE VIEW v_member_loans AS
SELECT m.member_id, m.first_name, m.last_name, l.loan_id, b.title, l.loan_date, l.due_date, l.return_date, l.status
FROM members m
JOIN loans l ON m.member_id = l.member_id
JOIN books b ON l.book_id = b.book_id;

-- 6) Stored procedure (example: adjust copies safely)
DELIMITER //
CREATE PROCEDURE adjust_copies(IN in_book_id INT, IN delta INT, IN by_staff INT)
BEGIN
  DECLARE new_total INT;
  SELECT total_copies INTO new_total FROM books WHERE book_id = in_book_id FOR UPDATE;
  SET new_total = new_total + delta;
  IF new_total < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Resulting total_copies cannot be negative';
  ELSE
    UPDATE books SET total_copies = new_total, available_copies = available_copies + delta WHERE book_id = in_book_id;
    INSERT INTO inventory_audit (book_id, changed_by_staff, change_delta, reason)
    VALUES (in_book_id, by_staff, delta, CONCAT('adjust_copies by staff ', IFNULL(by_staff,'unknown')));
  END IF;
END;
//
DELIMITER ;

SHOW TABLES;