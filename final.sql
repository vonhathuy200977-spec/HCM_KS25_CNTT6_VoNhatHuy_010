CREATE DATABASE final;
USE final;

-- tạo bảng customers
CREATE TABLE Customers (
    customer_id VARCHAR(10) PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    phone_number VARCHAR(10) NOT NULL UNIQUE,
    email VARCHAR(50) NOT NULL,
    join_date DATE NOT NULL DEFAULT (CURRENT_DATE)
);
-- tạo bảng insurance_package
CREATE TABLE Insurance_Packages (
    package_id VARCHAR(10) PRIMARY KEY,
    package_name VARCHAR(50) NOT NULL,
    max_limit DECIMAL(12,2) NOT NULL CHECK (max_limit > 0),
    base_premium DECIMAL(10,2) NOT NULL CHECK (base_premium > 0)
);
-- tạo bảng polices
CREATE TABLE Policies (
    policy_id VARCHAR(10) PRIMARY KEY,
    customer_id VARCHAR(10) NOT NULL,
    package_id VARCHAR(10) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(10) NOT NULL CHECK (status IN ('Active', 'Expired', 'Cancelled')),
    CHECK (end_date > start_date),
    CONSTRAINT fk_pol_customer FOREIGN KEY (customer_id) REFERENCES Customers(customer_id) ON UPDATE CASCADE,
    CONSTRAINT fk_pol_package FOREIGN KEY (package_id) REFERENCES Insurance_Packages(package_id) ON DELETE NO ACTION
);
-- tạo bảng claims
CREATE TABLE Claims (
    claim_id VARCHAR(10) PRIMARY KEY,
    policy_id VARCHAR(10) NOT NULL,
    claim_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    claim_amount DECIMAL(12,2) NOT NULL CHECK (claim_amount > 0),
    status VARCHAR(10) NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Approved','Rejected')),

    CONSTRAINT fk_claim_policy FOREIGN KEY (policy_id) REFERENCES Policies(policy_id)
);
-- tạo bảng Claim_Processing_Log
CREATE TABLE Claim_Processing_Log (
    log_id VARCHAR(20) PRIMARY KEY,
    claim_id VARCHAR(10) NOT NULL,
    action_detail TEXT NOT NULL,
    recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processor VARCHAR(50) NOT NULL,
    CONSTRAINT fk_log_claim FOREIGN KEY (claim_id) REFERENCES Claims(claim_id)
);
-- thêm bản ghi customer
INSERT INTO Customers VALUES
('C001','Nguyen Hoang Long','0901112223','long.nh@gmail.com','2024-01-15'),
('C002','Tran Thi Kim Anh','0988877766','anh.tk@yahoo.com','2024-03-10'),
('C003','Le Hoang Nam','0903334445','nam.lh@outlook.com','2025-05-20'),
('C004','Pham Minh Duc','0355556667','duc.pm@gmail.com','2025-08-12'),
('C005','Hoang Thu Thao','0779998881','thao.ht@gmail.com','2026-01-01');
-- thêm bản ghi Insurance_Packages
INSERT INTO Insurance_Packages VALUES
('PKG01','Bảo hiểm sức khỏe Gold',500000000,5000000),
('PKG02','Bảo hiểm Ô tô Liberty',1000000000, 15000000),
('PKG03','Bảo hiểm Nhân thọ An bình',2000000000,25000000),
('PKG04','Bảo hiểm Du lịch Quốc Tế',100000000,1000000),
('PKG05','Bảo hiểm Tai nạn 24/7',200000000,2500000);
-- thêm bản ghi policies
INSERT INTO Policies VALUES
('POL101','C001','PKG01','2024-01-15','2025-01-15','Expired'),
('POL102','C002','PKG02','2024-03-10','2026-03-10','Active'),
('POL103','C003','PKG03','2025-05-20','2035-05-20','Active'),
('POL104','C004','PKG04','2025-08-12','2025-09-12','Expired'),
('POL105','C005','PKG01','2026-01-01','2027-01-01','Active');
-- thêm bản ghi claim
INSERT INTO Claims VALUES
('CLM901','POL102','2024-06-15',12000000,'Approved'),
('CLM902','POL103','2024-10-20',50000000,'Pending'),
('CLM903','POL101','2024-11-05',5500000,'Approved'),
('CLM904','POL105','2026-01-15',2000000,'Rejected'),
('CLM905','POL102','2025-02-10',120000000,'Approved');
-- thêm bản ghi Claim_Processing_Log
INSERT INTO Claim_Processing_Log VALUES
('L001','CLM901','Đã nhận hồ sơ hiện trường','2024-06-15 09:00:00','Admin_01'),
('L002','CLM901','Chấp nhận bồi thường xe tai nạn','2024-06-20 14:30:00','Admin_01'),
('L003','CLM902','Đang thẩm định hồ sơ bệnh án','2025-10-21 10:00:00','Admin_02'),
('L004','CLM904','Từ chối do lỗi cố ý khách hàng','2026-01-16 16:00:00','Admin_03'),
('L005','CLM905','Đã thanh toán qua chuyển khoản','2025-02-15 08:30:00','Accountant_01');

SET SQL_SAFE_UPDATES = 0; 
UPDATE Insurance_Packages
SET base_premium = base_premium * 1.15
WHERE max_limit > 500000000;

DELETE FROM Claim_Processing_Log
WHERE recorded_at < '2025-06-20';

SELECT *
FROM Policies
WHERE status = 'Active'
AND YEAR(end_date) = 2026;
SELECT full_name, email FROM Customers
WHERE full_name LIKE '%Hoang%' AND YEAR(join_date) >= 2025;

SELECT *
FROM Claims
ORDER BY claim_amount DESC
LIMIT 3 OFFSET 1;

SELECT p.policy_id, p.status, c.claim_id, c.claim_amount, c.status AS claim_status
FROM Policies AS p
LEFT JOIN Claims c
ON p.policy_id = c.policy_id;

SELECT c.customer_id, c.full_name,SUM(cl.claim_amount)
FROM Customers AS c
JOIN Policies p
    ON c.customer_id = p.customer_id
JOIN Claims cl
    ON p.policy_id = cl.policy_id
WHERE cl.status = 'Approved'
GROUP BY c.customer_id, c.full_name
HAVING SUM(cl.claim_amount) > 50000000;

SELECT ip.package_id,ip.package_name,COUNT(p.policy_id)
FROM Insurance_Packages AS ip
JOIN Policies p
    ON ip.package_id = p.package_id
GROUP BY ip.package_id, ip.package_name
ORDER BY total_registration DESC
LIMIT 1;

CREATE INDEX idx_policy_status_startdate
ON Policies(status, start_date);

CREATE VIEW vw_customer_summary AS
SELECT c.customer_id, c.full_name,COUNT(p.policy_id) AS total_policies,SUM(ip.base_premium) AS total_premium
FROM Customers AS c
JOIN Policies p
    ON c.customer_id = p.customer_id
JOIN Insurance_Packages ip
    ON p.package_id = ip.package_id
GROUP BY c.customer_id, c.full_name;
DELIMITER //

CREATE TRIGGER trg_claim_approved
AFTER UPDATE ON Claims
FOR EACH ROW
BEGIN
    IF NEW.status = 'Approved'
    AND OLD.status <> 'Approved' THEN
        INSERT INTO Claim_Processing_Log (log_id,claim_id,action_detail,recorded_at,processor)
        VALUES (CONCAT('L_', NEW.claim_id),NEW.claim_id,'PAYMENT PROCESSED TO CUSTOMER',NOW(),'SYSTEM');
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_prevent_delete_active_policy
BEFORE DELETE ON Policies
FOR EACH ROW
BEGIN
    IF OLD.status = 'Active' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ko thể xóa trạng thái hoạt động';
    END IF;
END //
DELIMITER ;

-- ĐẦU VÀO claim_id đầu ra message (out varchar) với giá trị 'exceed ' nếu claim_amount lớn hơn max_limit , 'valid' nếu claim amount nhỏ hơn max limit