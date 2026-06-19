package com.glaucoma.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.glaucoma.entity.PatientMedication;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface PatientMedicationMapper extends BaseMapper<PatientMedication> {
}
