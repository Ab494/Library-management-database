# Library Management Database - SQL deliverable

## Overview
This repository contains `library_db.sql` — a full MySQL schema for a Library Management system. It includes tables, constraints, relationships, sample data and a stored procedure.

## Files
- library_db.sql : schema + sample data
- README.md : this file

## How to import
1. Ensure MySQL is running.
2. Run:
   mysql -u <user> -p < library_db.sql

## Key entities & relationships
- books, authors (many-to-many via book_authors)
- books, categories (many-to-many via book_categories)
- members, loans (one-to-many)
- staff issues loans (staff -> loans)

## Sample queries
- List currently borrowed books:
  SELECT m.first_name, m.last_name, b.title, l.loan_date, l.due_date
  FROM loans l JOIN members m ON l.member_id = m.member_id
  JOIN books b ON l.book_id = b.book_id WHERE l.status = 'BORROWED';
