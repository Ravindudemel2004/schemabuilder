# MongoDB Schema Builder

A visual tool for designing MongoDB/Mongoose schemas with live code preview and export.

## Features

- **Model configuration** — set model name and generate Mongoose code on the fly
- **Field editor** — add fields with name, data type, and constraints (required, unique)
- **Data types** — String, Number, Boolean, Date, ObjectId, Array, Object
- **Enums** — define allowed values for String fields (comma-separated)
- **References** — set `ref` model for ObjectId fields
- **Arrays** — define item type for Array fields
- **Defaults** — set default values for fields
- **Live preview** — see generated Mongoose code in real time
- **Export** — copy to clipboard or download a `.js` model file

## Getting Started

### Install dependencies

```bash
npm install
```

### Run the development server

```bash
npm run dev
```

### Build for production

```bash
npm run build
```

### Preview production build

```bash
npm run preview
```

## Project Structure

```
src/
├── App.jsx           # Main app: state, fields list, model config, export actions
├── main.jsx          # React entry point
├── index.css         # Global styles + Tailwind directives
├── components/
│   └── FieldItem.jsx # Individual field editor row
└── utils/
    └── codeGenerator.js  # Mongoose code generation + syntax highlighting
```

## Tech Stack

- React (Vite)
- Tailwind CSS
- Lucide React (icons)
- JavaScript

## License

MIT