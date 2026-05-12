create database ss14_b5;
use ss14_b5;

use rikkeiclinicdb;

-- phần a: phân tích và đề xuất giải pháp

-- định nghĩa i/o

-- input
-- p_patient_id     : mã bệnh nhân
-- p_amount         : số tiền thanh toán

-- output
-- p_message        : thông báo trạng thái

-- loại tham số sử dụng
-- in   : nhận dữ liệu đầu vào
-- out  : trả về thông báo kết quả xử lý


-- đề xuất chiến lược xử lý

-- chiến lược 1
-- cập nhật trực tiếp và chỉ dùng exception mặc định

-- quy trình
-- update ví bệnh nhân
-- update công nợ bệnh nhân
-- nếu database phát sinh lỗi thì rollback

-- ưu điểm
-- code ngắn gọn
-- dễ triển khai

-- nhược điểm
-- không kiểm tra dữ liệu trước
-- có nguy cơ ví bị âm
-- phụ thuộc hoàn toàn vào exception sql
-- khó kiểm soát lỗi nghiệp vụ


-- chiến lược 2
-- kiểm tra dữ liệu trước khi cập nhật

-- quy trình
-- kiểm tra số tiền thanh toán
-- kiểm tra số dư ví
-- nếu dữ liệu không hợp lệ thì rollback ngay
-- chỉ cập nhật khi mọi điều kiện đều đúng

-- ưu điểm
-- an toàn dữ liệu
-- tránh phát sinh ví âm
-- chủ động kiểm soát lỗi nghiệp vụ
-- dễ bảo trì và mở rộng

-- nhược điểm
-- code dài hơn
-- nhiều bước xử lý hơn


-- bảng so sánh

-- chiến lược 1
-- ưu điểm  : đơn giản, ít code
-- nhược điểm : thiếu kiểm soát nghiệp vụ, dễ gây sai lệch dữ liệu

-- chiến lược 2
-- ưu điểm  : an toàn, ổn định, kiểm soát tốt dữ liệu
-- nhược điểm : triển khai phức tạp hơn

-- lựa chọn giải pháp
-- chọn chiến lược 2
-- vì đảm bảo tính toàn vẹn dữ liệu và tránh thất thoát tiền


-- phần b: thiết kế luồng xử lý

-- bước 1
-- start transaction

-- bước 2
-- kiểm tra số tiền thanh toán phải lớn hơn 0

-- bước 3
-- truy xuất số dư ví hiện tại

-- bước 4
-- kiểm tra số dư có đủ thanh toán không

-- bước 5
-- nếu không hợp lệ
-- rollback transaction
-- trả thông báo lỗi

-- bước 6
-- nếu hợp lệ
-- update trừ tiền ví

-- bước 7
-- update giảm công nợ

-- bước 8
-- commit transaction

-- bước 9
-- trả thông báo thành công


-- triển khai procedure

drop procedure if exists payhospitalfee;

delimiter //

create procedure payhospitalfee(
    in p_patient_id int,
    in p_amount decimal(18,2),
    out p_message varchar(255)
)
begin

    declare v_balance decimal(18,2);

    -- bắt lỗi sql
    declare exit handler for sqlexception
    begin
        rollback;

        set p_message = 'loi he thong - giao dich da rollback';
    end;

    -- khởi tạo transaction
    start transaction;

    -- kiểm tra số tiền hợp lệ
    if p_amount <= 0 then

        rollback;

        set p_message = 'loi: so tien thanh toan phai lon hon 0';

    else

        -- lấy số dư ví
        select balance
        into v_balance
        from wallets
        where patient_id = p_patient_id;

        -- kiểm tra số dư ví
        if v_balance < p_amount then

            rollback;

            set p_message = 'loi: so du vi khong du';

        else

            -- trừ tiền trong ví
            update wallets
            set balance = balance - p_amount
            where patient_id = p_patient_id;

            -- giảm công nợ
            update patient_invoices
            set total_due = total_due - p_amount
            where patient_id = p_patient_id;

            -- xác nhận transaction
            commit;

            set p_message = 'thanh toan thanh cong';

        end if;

    end if;

end //

delimiter ;


-- nghiệm thu

-- trường hợp 1
-- giao dịch hợp lệ

call payhospitalfee(
    1,
    100000,
    @message
);

select @message;

select *
from wallets
where patient_id = 1;

select *
from patient_invoices
where patient_id = 1;


-- trường hợp 2
-- số dư ví không đủ

call payhospitalfee(
    2,
    200000,
    @message
);

select @message;

select *
from wallets
where patient_id = 2;


-- trường hợp 3
-- truyền số âm

call payhospitalfee(
    1,
    -50000,
    @message
);

select @message;