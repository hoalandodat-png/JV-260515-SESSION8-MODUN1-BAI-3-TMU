-- 1. Tạo schema bai3
CREATE SCHEMA IF NOT EXISTS bai3;

-- 2. Tạo bảng employees
CREATE TABLE bai3.employees (
                                emp_id SERIAL PRIMARY KEY,
                                emp_name VARCHAR(100),
                                job_level INT,
                                salary NUMERIC
);
-- Công ty muốn cập nhật mức lương mới cho từng nhân viên dựa trên job_level:
-- Level 1 → tăng 5%
-- Level 2 → tăng 10%
-- Level 3 → tăng 15%
CREATE OR REPLACE PROCEDURE bai3.update_all_salaries()
    LANGUAGE plpgsql
AS $$
DECLARE
    r_emp RECORD;              -- Biến record để hứng từng dòng dữ liệu nhân viên
    v_new_salary NUMERIC;      -- Biến lưu mức lương mới sau khi tính toán
    v_increase_rate NUMERIC;   -- Biến lưu tỷ lệ phần trăm được tăng
BEGIN
    -- Vòng lặp duyệt qua toàn bộ nhân viên trong công ty
    FOR r_emp IN SELECT * FROM bai3.employees
        LOOP
            -- Kiểm tra level để quyết định tỷ lệ tăng lương
            IF r_emp.job_level = 1 THEN
                v_increase_rate := 0.05;  -- Tăng 5%
            ELSIF r_emp.job_level = 2 THEN
                v_increase_rate := 0.10;  -- Tăng 10%
            ELSIF r_emp.job_level = 3 THEN
                v_increase_rate := 0.15;  -- Tăng 15%
            ELSE
                v_increase_rate := 0;     -- Các level khác (nếu có) thì giữ nguyên
            END IF;

            -- Tính toán lương mới: Lương cũ + (Lương cũ * Tỷ lệ tăng)
            v_new_salary := r_emp.salary + (r_emp.salary * v_increase_rate);

            -- Cập nhật mức lương mới vào bảng cho nhân viên hiện tại
            UPDATE bai3.employees
            SET salary = v_new_salary
            WHERE emp_id = r_emp.emp_id;

        END LOOP;

    -- Báo cáo sau khi vòng lặp chạy xong toàn bộ
    RAISE NOTICE '✅ Đã hoàn tất việc rà soát và cập nhật lương cho toàn bộ nhân viên!';
END;
$$;

CREATE OR REPLACE PROCEDURE bai3.adjust_salary(
    p_emp_id INT,
    OUT p_new_salary NUMERIC
)
    LANGUAGE plpgsql
AS $$
DECLARE
    v_job_level INT;           -- Biến để chứa level hiện tại của nhân viên
    v_increase_rate NUMERIC;   -- Biến để chứa tỷ lệ tăng
BEGIN
    -- Bước 1: Tìm nhân viên theo ID và lấy job_level của họ ra
    SELECT job_level INTO v_job_level
    FROM bai3.employees
    WHERE emp_id = p_emp_id;

    -- Kiểm tra nhỡ đâu người dùng nhập mã ID không tồn tại
    IF NOT FOUND THEN
        RAISE EXCEPTION '❌ Lỗi: Không tìm thấy nhân viên nào có ID = %', p_emp_id;
    END IF;

    -- Bước 2: Rẽ nhánh để xác định tỷ lệ tăng lương dựa trên Level
    IF v_job_level = 1 THEN
        v_increase_rate := 0.05;
    ELSIF v_job_level = 2 THEN
        v_increase_rate := 0.10;
    ELSIF v_job_level = 3 THEN
        v_increase_rate := 0.15;
    ELSE
        v_increase_rate := 0;
    END IF;

    -- Bước 3: Vừa CẬP NHẬT lương, vừa TRẢ VỀ kết quả lương mới nhét vào biến OUT
    UPDATE bai3.employees
    SET salary = salary + (salary * v_increase_rate)
    WHERE emp_id = p_emp_id
    RETURNING salary INTO p_new_salary;
    -- Lệnh RETURNING cực kỳ xịn: Nó lấy luôn giá trị vừa UPDATE xong gán thẳng vào p_new_salary

END;
$$;

DO $$
    DECLARE
        -- Khai báo một biến tạm để hứng dữ liệu từ Procedure trả ra
        v_result_salary NUMERIC;
    BEGIN
        -- Gọi Procedure, truyền vào ID = 3, và đưa biến v_result_salary vào để "hứng" lương mới
        CALL bai3.adjust_salary(3, v_result_salary);

        -- In kết quả ra màn hình console để kiểm tra
        RAISE NOTICE '💰 Báo cáo: Mức lương mới của nhân viên ID 3 sau khi cập nhật là: %', v_result_salary;
    END;
$$;