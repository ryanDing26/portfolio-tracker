FROM node:18-alpine

WORKDIR /app
COPY package*.json ./
RUN npm install 2>/dev/null || echo "No package.json yet"

COPY . .
EXPOSE 3000
CMD ["npm", "start"]
