package com.glaucoma.dto;

import lombok.Data;
import java.util.List;

@Data
public class PatientVO {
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
    private List<String> symptoms;
    private List<String> medications;
    private List<String> complications;
}
