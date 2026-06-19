package com.glaucoma;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
@MapperScan("com.glaucoma.mapper")
public class GlaucomaApplication {
    public static void main(String[] args) {
        SpringApplication.run(GlaucomaApplication.class, args);
    }
}
