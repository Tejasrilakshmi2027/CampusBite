from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    app_name: str = "CampusBite"
    environment: str = "development"
    api_v1_prefix: str = "/api/v1"
    mongodb_uri: str = "mongodb://127.0.0.1:27017"
    mongodb_database: str = "campusbite"
    jwt_secret: str = "development-only-change-this-secret-32-chars"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 720
    cors_origins: str = "*"
    min_privacy_group_size: int = 5
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    @property
    def cors_origin_list(self):
        return [x.strip() for x in self.cors_origins.split(",") if x.strip()]

settings = Settings()
