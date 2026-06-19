package com.glaucoma.controller;

import com.glaucoma.common.Result;
import com.glaucoma.dto.*;
import com.glaucoma.service.PatientService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Slf4j
@RestController
@RequestMapping("/api/patients")
@CrossOrigin(originPatterns = "*")
@RequiredArgsConstructor
public class PatientController {

    private final PatientService patientService;

    @GetMapping("/health")
    public Result<String> health() {
        return Result.ok("ok");
    }

    @GetMapping
    public Result<List<PatientVO>> getAllPatients() {
        log.info("GET /api/patients");
        return Result.ok(patientService.getAllPatients());
    }

    @GetMapping("/heatmap")
    public Result<List<HeatmapCellVO>> getHeatmapData() {
        log.info("GET /api/patients/heatmap");
        return Result.ok(patientService.getHeatmapData());
    }

    @GetMapping("/network")
    public Result<NetworkDataVO> getNetworkData() {
        log.info("GET /api/patients/network");
        return Result.ok(patientService.getNetworkData());
    }
}
