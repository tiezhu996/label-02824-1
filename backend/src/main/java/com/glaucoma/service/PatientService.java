package com.glaucoma.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.glaucoma.dto.*;
import com.glaucoma.entity.*;
import com.glaucoma.mapper.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class PatientService {

    private final PatientMapper patientMapper;
    private final PatientSymptomMapper symptomMapper;
    private final PatientMedicationMapper medicationMapper;
    private final PatientComplicationMapper complicationMapper;

    /**
     * 获取所有患者完整数据（含症状、药物、并发症）
     */
    public List<PatientVO> getAllPatients() {
        log.info("查询所有患者数据");
        List<Patient> patients = patientMapper.selectList(null);
        if (patients.isEmpty()) return Collections.emptyList();

        List<Long> ids = patients.stream().map(Patient::getId).toList();

        Map<Long, List<String>> symptomMap = groupByPatientId(
            symptomMapper.selectList(new LambdaQueryWrapper<PatientSymptom>().in(PatientSymptom::getPatientId, ids)),
            PatientSymptom::getPatientId, PatientSymptom::getSymptomName
        );
        Map<Long, List<String>> medMap = groupByPatientId(
            medicationMapper.selectList(new LambdaQueryWrapper<PatientMedication>().in(PatientMedication::getPatientId, ids)),
            PatientMedication::getPatientId, PatientMedication::getMedicationName
        );
        Map<Long, List<String>> compMap = groupByPatientId(
            complicationMapper.selectList(new LambdaQueryWrapper<PatientComplication>().in(PatientComplication::getPatientId, ids)),
            PatientComplication::getPatientId, PatientComplication::getComplicationName
        );

        return patients.stream().map(p -> {
            PatientVO vo = new PatientVO();
            vo.setId(p.getId());
            vo.setName(p.getName());
            vo.setAge(p.getAge());
            vo.setGender(p.getGender());
            vo.setGlaucomaType(p.getGlaucomaType());
            vo.setIop(p.getIop());
            vo.setCupDiscRatio(p.getCupDiscRatio());
            vo.setRnflThickness(p.getRnflThickness());
            vo.setCornealThickness(p.getCornealThickness());
            vo.setFamilyHistory(p.getFamilyHistory());
            vo.setSymptoms(symptomMap.getOrDefault(p.getId(), Collections.emptyList()));
            vo.setMedications(medMap.getOrDefault(p.getId(), Collections.emptyList()));
            vo.setComplications(compMap.getOrDefault(p.getId(), Collections.emptyList()));
            return vo;
        }).toList();
    }

    /**
     * 获取热力图聚合数据
     */
    public List<HeatmapCellVO> getHeatmapData() {
        log.info("查询热力图聚合数据");
        List<PatientVO> patients = getAllPatients();
        Map<String, Integer> typeTotals = new HashMap<>();
        Map<String, Integer> cellCounts = new HashMap<>();

        patients.forEach(p -> {
            typeTotals.merge(p.getGlaucomaType(), 1, Integer::sum);
            p.getSymptoms().forEach(s -> {
                String key = p.getGlaucomaType() + "||" + s;
                cellCounts.merge(key, 1, Integer::sum);
            });
        });

        return cellCounts.entrySet().stream().map(e -> {
            String[] parts = e.getKey().split("\\|\\|");
            HeatmapCellVO vo = new HeatmapCellVO();
            vo.setGlaucomaType(parts[0]);
            vo.setSymptom(parts[1]);
            vo.setCount(e.getValue());
            vo.setTotal(typeTotals.getOrDefault(parts[0], 0));
            return vo;
        }).toList();
    }

    /**
     * 获取网络图数据
     */
    public NetworkDataVO getNetworkData() {
        log.info("查询网络图数据");
        List<PatientVO> patients = getAllPatients();
        Map<String, NetworkDataVO.NetworkNode> nodeMap = new HashMap<>();
        Map<String, NetworkDataVO.NetworkEdge> edgeMap = new HashMap<>();

        patients.forEach(p -> {
            addNode(nodeMap, p.getGlaucomaType(), "diagnosis");
            p.getSymptoms().forEach(s -> {
                addNode(nodeMap, s, "symptom");
                addEdge(edgeMap, p.getGlaucomaType(), s);
            });
            p.getMedications().forEach(m -> {
                addNode(nodeMap, m, "medication");
                addEdge(edgeMap, p.getGlaucomaType(), m);
            });
            p.getComplications().forEach(c -> {
                addNode(nodeMap, c, "complication");
                addEdge(edgeMap, p.getGlaucomaType(), c);
            });
        });

        NetworkDataVO vo = new NetworkDataVO();
        vo.setNodes(new ArrayList<>(nodeMap.values()));
        vo.setEdges(edgeMap.values().stream().filter(e -> e.getWeight() >= 3).collect(Collectors.toList()));
        return vo;
    }

    private void addNode(Map<String, NetworkDataVO.NetworkNode> map, String name, String type) {
        map.computeIfAbsent(name, k -> {
            NetworkDataVO.NetworkNode n = new NetworkDataVO.NetworkNode();
            n.setId(name);
            n.setName(name);
            n.setType(type);
            n.setCount(0);
            return n;
        });
        map.get(name).setCount(map.get(name).getCount() + 1);
    }

    private void addEdge(Map<String, NetworkDataVO.NetworkEdge> map, String source, String target) {
        String key = source.compareTo(target) < 0 ? source + "||" + target : target + "||" + source;
        map.computeIfAbsent(key, k -> {
            NetworkDataVO.NetworkEdge e = new NetworkDataVO.NetworkEdge();
            e.setSource(source);
            e.setTarget(target);
            e.setWeight(0);
            return e;
        });
        map.get(key).setWeight(map.get(key).getWeight() + 1);
    }

    private <T> Map<Long, List<String>> groupByPatientId(List<T> list,
            java.util.function.Function<T, Long> idFn,
            java.util.function.Function<T, String> nameFn) {
        return list.stream().collect(Collectors.groupingBy(idFn,
            Collectors.mapping(nameFn, Collectors.toList())));
    }
}
