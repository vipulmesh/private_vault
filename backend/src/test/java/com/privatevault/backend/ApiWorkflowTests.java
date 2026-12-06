package com.privatevault.backend;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.privatevault.backend.storage.ObjectStorage;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class ApiWorkflowTests {
    @Autowired
    MockMvc mockMvc;

    @Autowired
    ObjectMapper objectMapper;

    @MockitoBean
    ObjectStorage objectStorage;

    @Test
    void registrationLoginUnauthorizedAndCrossUserAccess() throws Exception {
        register("alice", "alice@example.com");
        String bob = register("bob", "bob@example.com");

        String aliceToken = login("alice@example.com", "password123");

        String invalidBody = """
                {"email":"alice@example.com","password":"wrong-password"}
                """;
        mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(invalidBody))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(get("/api/v1/files"))
                .andExpect(status().isUnauthorized());

        MockMultipartFile upload = new MockMultipartFile(
                "file", "private.txt", "text/plain", "private data".getBytes());
        String response = mockMvc.perform(multipart("/api/v1/files/upload")
                        .file(upload)
                        .header("Authorization", "Bearer " + aliceToken))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        JsonNode json = objectMapper.readTree(response);
        String fileId = json.get("id").asText();

        mockMvc.perform(get("/api/v1/files/" + fileId)
                        .header("Authorization", "Bearer " + bob))
                .andExpect(status().isNotFound());
    }

    private String register(String username, String email) throws Exception {
        String body = """
                {"username":"%s","email":"%s","password":"password123"}
                """.formatted(username, email);
        mockMvc.perform(post("/api/v1/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isCreated());
        return login(email, "password123");
    }

    private String login(String email, String password) throws Exception {
        String body = """
                {"email":"%s","password":"%s"}
                """.formatted(email, password);
        String response = mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(response).get("accessToken").asText();
    }
}
