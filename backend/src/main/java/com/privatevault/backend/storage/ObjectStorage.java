package com.privatevault.backend.storage;

import java.io.InputStream;

public interface ObjectStorage {
    void upload(String objectKey, InputStream input, long size, String contentType);
    InputStream download(String objectKey);
    void delete(String objectKey);
    boolean exists(String objectKey);
}
