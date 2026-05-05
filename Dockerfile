# 第一阶段：构建环境
FROM golang:1.24-alpine AS builder

# 安装 Git，因为 AI Agent 环境需要 Git 历史记录，且部分 Go 依赖可能需要 Git 下载
RUN apk add --no-cache git

# 设置工作目录
WORKDIR /app

# 先拷贝依赖文件，利用 Docker 缓存机制加速后续构建
COPY go.mod go.sum ./
RUN go mod download

# 拷贝项目所有文件（包括 .git 目录，满足测试环境对历史记录的需求）
COPY . .

# 编译应用
# CGO_ENABLED=0 确保生成的二进制文件不依赖动态链接库，提高在轻量级镜像中的兼容性
RUN CGO_ENABLED=0 GOOS=linux go build -o zachary-service lookup.go

# 第二阶段：运行环境
FROM alpine:latest

# 安装基础证书，确保程序可以正常访问 HTTPS 接口（如 ipquery.io）
RUN apk --no-cache add ca-certificates

# 设置最终运行的工作目录
WORKDIR /app

# 从构建阶段拷贝编译好的二进制文件
COPY --from=builder /app/zachary-service .

# 如果将来扩展为 Web 服务，请取消下方 EXPOSE 的注释并映射对应端口
# EXPOSE 8080

# 启动命令
# 容器启动时直接运行编译好的服务
ENTRYPOINT ["./zachary-service"]
