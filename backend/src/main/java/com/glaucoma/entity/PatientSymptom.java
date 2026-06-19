package com.glaucoma.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;

@Data
@TableName("patient_symptom")
public class PatientSymptom {
    @TableId(type = IdType.AUTO)
    private Long id;
    private Long patientId;
    private String symptomName;
}
