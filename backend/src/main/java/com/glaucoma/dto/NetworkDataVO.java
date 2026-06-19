package com.glaucoma.dto;

import lombok.Data;
import java.util.List;

@Data
public class NetworkDataVO {
    private List<NetworkNode> nodes;
    private List<NetworkEdge> edges;

    @Data
    public static class NetworkNode {
        private String id;
        private String name;
        private String type;
        private Integer count;
    }

    @Data
    public static class NetworkEdge {
        private String source;
        private String target;
        private Integer weight;
    }
}
