FROM golang:1.21-alpine

WORKDIR /app

# Copy go mod files if they exist
COPY go.mod go.sum ./
RUN go mod download 2>/dev/null || true

# Copy source code
COPY . .

# Initialize module if needed and get dependencies
RUN go mod init portfolio-tracker 2>/dev/null || true
RUN go get github.com/ethereum/go-ethereum@latest || true
RUN go get github.com/go-redis/redis/v8 || true
RUN go get github.com/gorilla/mux || true
RUN go get github.com/gorilla/handlers || true
RUN go get github.com/jackc/pgx/v4 || true
RUN go get github.com/joho/godotenv || true

EXPOSE 8080

CMD ["go", "run", "main.go"]