import express from "express";

type Note = {
  id: number;
  text: string;
};

const port = Number(process.env["PORT"] ?? 3000);

const notes: Note[] = [
  { id: 1, text: "Images are read-only" },
  { id: 2, text: "A container runs as long as its main process does" },
];

const app = express();

app.use((req, res, next) => {
  console.log(`${req.method} ${req.url}`);
  next();
});

app.get("/", (req, res) => {
  res.json({ message: "Hello from the notes API" });
});

app.get("/notes", (req, res) => {
  res.json(notes);
});

const server = app.listen(port, () => {
  console.log(`Notes API listening on port ${port}`);
});
