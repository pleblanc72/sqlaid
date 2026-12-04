CREATE DATABASE SCOPED CREDENTIAL
    [https://your-resource.openai.azure.com]
WITH
    IDENTITY = 'HTTPEndpointHeaders',
    SECRET = '{"api-key":"123abc"}';