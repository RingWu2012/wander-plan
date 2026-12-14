package cn.wym.wander.task;

import cn.wym.wander.task.config.ClassicPlanEnhanceProperties;
import cn.wym.wander.task.config.ClassicPlanImageSyncProperties;
import cn.wym.wander.task.config.ClassicPlanSyncProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
@EnableConfigurationProperties({
        ClassicPlanSyncProperties.class,
        ClassicPlanImageSyncProperties.class,
        ClassicPlanEnhanceProperties.class
})
public class WanderPlanTaskApplication {

    public static void main(String[] args) {
        SpringApplication.run(WanderPlanTaskApplication.class, args);
    }
}
