import { AnimalDetectionPort, AnimalDetectionResult } from '../../application/ports/AnimalDetectionPort';

const MODEL_ID = 'Xenova/clip-vit-base-patch32';

// Precisión del modelo: «fp32» (por defecto, ~750 MB de RAM) o «q8» (cuantizado,
// ~330 MB y mismos resultados en las pruebas), para servidores con poca memoria.
const MODEL_DTYPE = process.env.CLIP_DTYPE?.trim() || 'fp32';

// Etiquetas positivas de animales
const ANIMAL_LABELS = [
  'a dog or puppy',
  'a cat or kitten',
  'a bird, horse, cow or wild animal',
];

// Etiquetas negativas 
const NON_ANIMAL_LABELS = [
  'a person, human face or selfie',
  'a room, furniture, desk or object',
  'a street, car, building or landscape',
  'a screenshot, text or document',
  'a cartoon, drawing, illustration, emoji, sticker or meme',
  
];

const ALL_CANDIDATE_LABELS = [...ANIMAL_LABELS, ...NON_ANIMAL_LABELS];

// La etiqueta animal debe ganar con margen para evitar aprobar dibujos, emojis y stickers.
const ANIMAL_THRESHOLD = 0.6;
const ANIMAL_MARGIN = 0.12;

const dynamicImport = new Function('specifier', 'return import(specifier)') as (
  specifier: string
) => Promise<any>;

let classifierPromise: Promise<any> | null = null;

function getClassifier(): Promise<any> {
  if (!classifierPromise) {
    console.log(` Cargando modelo IA local CLIP (${MODEL_ID}, ${MODEL_DTYPE})...`);
    classifierPromise = dynamicImport('@huggingface/transformers')
      .then(({ pipeline }) =>
        pipeline('zero-shot-image-classification', MODEL_ID, { dtype: MODEL_DTYPE }),
      )
      .then((classifier) => {
        console.log(' Modelo IA CLIP listo en memoria.');
        return classifier;
      })
      .catch((err) => {
        classifierPromise = null;
        throw err;
      });
  }
  return classifierPromise;
}

export class SmartVisionAdapter implements AnimalDetectionPort {
  static warmUp(): void {
    if (process.env.ANIMAL_DETECTOR !== 'mock') {
      getClassifier().catch((err) => console.warn('No se pudo precargar CLIP:', err));
    }
  }

  async detectAnimal(
    fileBuffer: Buffer,
    originalName: string,
    mimeType: string
  ): Promise<AnimalDetectionResult> {
    if (process.env.ANIMAL_DETECTOR === 'mock') {
      return this.mockDetect();
    }

    try {
      const { RawImage } = await dynamicImport('@huggingface/transformers');
      const classifier = await getClassifier();

      const blob = new Blob([new Uint8Array(fileBuffer)], { type: mimeType });
      const image = await RawImage.fromBlob(blob);

      const output: Array<{ label: string; score: number }> = await classifier(
        image,
        ALL_CANDIDATE_LABELS,
        { hypothesis_template: 'a photo of {}.' }
      );

      // Mostrar las 3 predicciones principales en la consola para depuración
      console.log(
        ' Resultado CLIP:',
        output.slice(0, 3).map((o) => `${o.label}: ${(o.score * 100).toFixed(1)}%`)
      );

      const topPrediction = output[0];
      const topAnimalPrediction = output
        .filter((o) => ANIMAL_LABELS.includes(o.label))
        .sort((a, b) => b.score - a.score)[0];
      const topNonAnimalPrediction = output
        .filter((o) => NON_ANIMAL_LABELS.includes(o.label))
        .sort((a, b) => b.score - a.score)[0];
      const animalScore = topAnimalPrediction?.score ?? 0;
      const nonAnimalScore = topNonAnimalPrediction?.score ?? 0;
      const hasAnimal =
        Boolean(topAnimalPrediction) &&
        animalScore >= ANIMAL_THRESHOLD &&
        animalScore - nonAnimalScore >= ANIMAL_MARGIN;

      let label = 'no_animal';
      if (hasAnimal) {
        if (topPrediction.label.includes('dog')) label = 'dog';
        else if (topPrediction.label.includes('cat')) label = 'cat';
        else label = 'other_animal';
      } else {
        label = topPrediction.label.includes('person') ? 'persona_detectada' : 'objeto_o_paisaje';
      }

      return {
        hasAnimal,
        confidence: Number((hasAnimal ? animalScore : Math.max(topPrediction.score, nonAnimalScore)).toFixed(2)),
        label,
      };
    } catch (err) {
      console.error(' Error al ejecutar CLIP sobre la imagen:', err);
      return {
        hasAnimal: false,
        confidence: 0,
        label: 'no_se_pudo_analizar',
      };
    }
  }

  private mockDetect(): AnimalDetectionResult {
    return { hasAnimal: true, confidence: 0.94, label: 'animal_detectado' };
  }
}