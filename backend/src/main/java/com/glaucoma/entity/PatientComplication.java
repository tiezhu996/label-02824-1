package com.glaucoma.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;

@Data
@TableName("patient_complication")
public class PatientComplication {
    @TableId(type = IdType.AUTO)
    private Long id;
    private Long patientId;
    private String complicationName;
}
