package com.glaucoma.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.Data;
import java.time.LocalDateTime;

@Data
@TableName("patient")
public class Patient {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String name;
    private Integer age;
    private String gender;
    private String glaucomaType;
    private Double iop;
    private Double cupDiscRatio;
    private Double rnflThickness;
    private Double cornealThickness;
    private Integer familyHistory;
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;
}
