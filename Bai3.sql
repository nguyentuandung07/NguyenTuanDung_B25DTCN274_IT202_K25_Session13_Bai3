-- Tạo bảng Price_Changes_Log
CREATE TABLE Price_Changes_Log (
    LogID INT PRIMARY KEY IDENTITY(1,1),
    MedicineID INT NOT NULL,
    OldPrice DECIMAL(10,2) NOT NULL,
    NewPrice DECIMAL(10,2) NOT NULL,
    ChangeStatus NVARCHAR(20) NOT NULL, -- 'TĂNG GIÁ' hoặc 'GIẢM GIÁ'
    PriceDifference DECIMAL(10,2) NOT NULL,
    ChangeDate DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (MedicineID) REFERENCES Medicines(MedicineID)
);

DELIMITER //
-- Tạo Trigger BEFORE UPDATE
CREATE TRIGGER before_update_medicines
    BEFORE UPDATE ON Medicines
    FOR EACH ROW
BEGIN
    DECLARE @MedicineID INT, @NewPrice DECIMAL(10,2), @OldPrice DECIMAL(10,2);
    SELECT @MedicineID = MedicineID, @NewPrice = Price
    FROM inserted;
    SELECT @OldPrice = Price
    FROM deleted;
    
    -- Kiểm tra giá mới có hợp lệ không (phải > 0)
    IF @NewPrice <= 0
    BEGIN
        RAISERROR('Lỗi: Giá thuốc mới không hợp lệ', 16, 1);
        RETURN;
    END
    -- Cập nhật record nếu giá mới khác giá cũ
    IF @NewPrice <> @OldPrice
    BEGIN
        -- Ghi log với trạng thái tương ứng
        INSERT INTO Price_Changes_Log (MedicineID, OldPrice, NewPrice, ChangeStatus, PriceDifference)
        VALUES (
            @MedicineID,
            @OldPrice,
            @NewPrice,
            CASE WHEN @NewPrice > @OldPrice THEN 'TĂNG GIÁ' ELSE 'GIẢM GIÁ' END,
            ABS(@NewPrice - @OldPrice)
        );
    END
    
    -- Thực hiện UPDATE bình thường
    UPDATE Medicines
    SET Price = inserted.Price,
        MedicineName = inserted.MedicineName,
        Quantity = inserted.Quantity,
        Unit = inserted.Unit,
        ManufacturerID = inserted.ManufacturerID
    FROM inserted
    WHERE Medicines.MedicineID = inserted.MedicineID;
END 
// DELIMITER;