 
 
DELIMITER //

CREATE PROCEDURE FindAvailableBed(
    IN p_Dept_Id INT,
    OUT p_Bed_Id INT
)
BEGIN

    SELECT bed_id
    INTO p_Bed_Id
    FROM Beds
    WHERE dept_id = p_Dept_Id
      AND patient_id IS NULL
    LIMIT 1;

END //

DELIMITER 

DELIMITER //

CREATE PROCEDURE ProcessHospitalAdmission(
    IN p_Patient_Id INT,
    IN p_Doctor_Id INT,
    IN p_Appointment_Date DATETIME,
    IN p_Dept_Id INT,
    OUT p_Message VARCHAR(255)
)
BEGIN
    DECLARE v_Bed_Id INT;
    DECLARE v_Department_Count INT;
    DECLARE v_Staying_Count INT;
    DECLARE v_New_Appointment_Id INT;

    START TRANSACTION;

    SELECT COUNT(*)
    INTO v_Department_Count
    FROM Departments
    WHERE dept_id = p_Dept_Id;

    IF v_Department_Count = 0 THEN
        SET p_Message = 'Từ chối: Khoa không tồn tại';
        ROLLBACK;

    ELSE

        SELECT COUNT(*)
        INTO v_Staying_Count
        FROM Beds
        WHERE patient_id = p_Patient_Id;
        
        IF v_Staying_Count > 0 THEN
            SET p_Message = 'Từ chối: Bệnh nhân đang lưu trú';
            ROLLBACK;

        ELSE

            CALL FindAvailableBed(p_Dept_Id, v_Bed_Id);

            IF v_Bed_Id IS NULL THEN
                SET p_Message = 'Từ chối: Khoa hiện đã hết giường';
                ROLLBACK;
            ELSE

                SELECT IFNULL(MAX(appointment_id), 0) + 1
                INTO v_New_Appointment_Id
                FROM Appointments;

                INSERT INTO Appointments(
                    appointment_id,
                    patient_id,
                    doctor_id,
                    appointment_date,
                    `status`
                )
                VALUES(v_New_Appointment_Id, p_Patient_Id, p_Doctor_Id, p_Appointment_Date, 'Pending' );

                UPDATE Beds
                SET patient_id = p_Patient_Id
                WHERE bed_id = v_Bed_Id;
                COMMIT;
                SET p_Message = CONCAT( 'Thành công: Bệnh nhân được xếp giường ', v_Bed_Id);
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;

CALL ProcessHospitalAdmission(3,101,'2026-06-20 09:00:00',2,@Message);
SELECT @Message