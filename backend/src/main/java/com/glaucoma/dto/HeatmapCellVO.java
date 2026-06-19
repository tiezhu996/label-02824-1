package com.glaucoma.dto;

import lombok.Data;

@Data
public class HeatmapCellVO {
    private String glaucomaType;
    private String symptom;
    private Integer count;
    private Integer total;
}
