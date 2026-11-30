-- Kirana bill sheet, normalised to 3NF (the worked example from the Part I slides)
DROP DATABASE IF EXISTS kirana_demo;
CREATE DATABASE kirana_demo CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE kirana_demo;

CREATE TABLE branch (
  branch_code  CHAR(4)     NOT NULL,
  branch_name  VARCHAR(40) NOT NULL,
  PRIMARY KEY (branch_code)
);

CREATE TABLE cashier (
  cashier_id   CHAR(3)     NOT NULL,
  cashier_name VARCHAR(40) NOT NULL,
  PRIMARY KEY (cashier_id)
);

CREATE TABLE category (
  category_code CHAR(3)     NOT NULL,
  category_name VARCHAR(30) NOT NULL,
  PRIMARY KEY (category_code)
);

CREATE TABLE product (
  product_code  CHAR(3)     NOT NULL,
  product_name  VARCHAR(40) NOT NULL,
  category_code CHAR(3)     NOT NULL,
  PRIMARY KEY (product_code),
  FOREIGN KEY (category_code) REFERENCES category (category_code)
);

CREATE TABLE bill (
  bill_no      CHAR(5)  NOT NULL,
  bill_at      DATETIME NOT NULL,
  branch_code  CHAR(4)  NOT NULL,
  cashier_id   CHAR(3)  NOT NULL,
  PRIMARY KEY (bill_no),
  FOREIGN KEY (branch_code) REFERENCES branch (branch_code),
  FOREIGN KEY (cashier_id)  REFERENCES cashier (cashier_id)
);

CREATE TABLE bill_line (
  bill_no      CHAR(5)      NOT NULL,
  product_code CHAR(3)      NOT NULL,
  qty          SMALLINT     NOT NULL,
  unit_price   DECIMAL(8,2) NOT NULL,
  PRIMARY KEY (bill_no, product_code),
  FOREIGN KEY (bill_no)      REFERENCES bill (bill_no) ON DELETE CASCADE,
  FOREIGN KEY (product_code) REFERENCES product (product_code),
  CHECK (qty > 0)
);

INSERT INTO branch   VALUES ('KTM1', 'New Road'), ('PKR1', 'Lakeside');
INSERT INTO cashier  VALUES ('C07', 'Sita Rai'), ('C08', 'Hari KC'), ('C12', 'Gita Thapa');
INSERT INTO category VALUES ('NDL', 'Noodles'), ('BEV', 'Beverages'), ('GRN', 'Grains'), ('PRC', 'Personal care');
INSERT INTO product  VALUES ('P01', 'Wai Wai Noodles', 'NDL'), ('P05', 'Coke 500ml', 'BEV'),
                            ('P09', 'Basmati Rice 5kg', 'GRN'), ('P11', 'Dettol Soap', 'PRC');
INSERT INTO bill     VALUES ('B1001', '2026-11-02 09:15:00', 'KTM1', 'C07'),
                            ('B1002', '2026-11-02 10:40:00', 'KTM1', 'C08'),
                            ('B1003', '2026-11-03 18:05:00', 'PKR1', 'C12');
INSERT INTO bill_line VALUES ('B1001', 'P01', 4, 25.00), ('B1001', 'P05', 2, 80.00), ('B1001', 'P09', 1, 950.00),
                             ('B1002', 'P05', 1, 80.00), ('B1002', 'P11', 3, 65.00),
                             ('B1003', 'P01', 10, 25.00), ('B1003', 'P09', 2, 940.00);
