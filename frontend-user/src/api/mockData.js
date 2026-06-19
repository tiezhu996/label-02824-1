/**
 * 青光眼模拟数据生成器
 * 生成符合临床特征的患者数据集
 */

const GLAUCOMA_TYPES = [
  '原发性开角型青光眼',
  '闭角型青光眼',
  '正常眼压性青光眼',
  '青少年型青光眼',
  '先天性青光眼',
  '继发性青光眼',
  '色素性青光眼',
  '剥脱性青光眼'
]

const SYMPTOMS = [
  '眼痛', '恶心', '隧道视力', '视力模糊', '光晕',
  '视野缺损', '头痛', '眼红', '畏光', '虹视',
  '眼胀', '夜盲', '复视', '流泪', '干眼'
]

const MEDICATIONS = [
  '噻吗洛尔', '拉坦前列素', '布林佐胺', '曲伏前列素',
  '毛果芸香碱', '溴莫尼定', '多佐胺', '比马前列素',
  '二甲双胍', '阿司匹林', '氨氯地平', '卡替洛尔'
]

const COMPLICATIONS = [
  '白内障', '糖尿病视网膜病变', '高血压', '糖尿病',
  '黄斑变性', '视网膜脱离', '角膜水肿', '虹膜炎',
  '玻璃体混浊', '视神经萎缩'
]

function rand(min, max) {
  return Math.random() * (max - min) + min
}

function randInt(min, max) {
  return Math.floor(rand(min, max + 1))
}

function pick(arr, count) {
  const shuffled = [...arr].sort(() => Math.random() - 0.5)
  return shuffled.slice(0, count)
}

/**
 * 根据青光眼类型生成符合临床特征的参数
 */
function generateClinicalParams(type) {
  const profiles = {
    '原发性开角型青光眼': { iopRange: [18, 30], cdrRange: [0.5, 0.85], rnflRange: [55, 85], ageRange: [40, 80], cornealRange: [500, 570] },
    '闭角型青光眼': { iopRange: [22, 45], cdrRange: [0.4, 0.75], rnflRange: [60, 90], ageRange: [50, 75], cornealRange: [510, 560] },
    '正常眼压性青光眼': { iopRange: [10, 20], cdrRange: [0.55, 0.8], rnflRange: [50, 80], ageRange: [45, 75], cornealRange: [490, 540] },
    '青少年型青光眼': { iopRange: [20, 35], cdrRange: [0.4, 0.7], rnflRange: [65, 95], ageRange: [10, 35], cornealRange: [520, 580] },
    '先天性青光眼': { iopRange: [18, 32], cdrRange: [0.45, 0.75], rnflRange: [60, 90], ageRange: [0, 10], cornealRange: [530, 600] },
    '继发性青光眼': { iopRange: [20, 40], cdrRange: [0.45, 0.8], rnflRange: [55, 85], ageRange: [30, 70], cornealRange: [500, 570] },
    '色素性青光眼': { iopRange: [18, 35], cdrRange: [0.4, 0.7], rnflRange: [65, 90], ageRange: [25, 50], cornealRange: [510, 560] },
    '剥脱性青光眼': { iopRange: [20, 38], cdrRange: [0.5, 0.8], rnflRange: [55, 80], ageRange: [60, 85], cornealRange: [500, 550] }
  }
  const p = profiles[type] || profiles['原发性开角型青光眼']
  return {
    iop: parseFloat(rand(p.iopRange[0], p.iopRange[1]).toFixed(1)),
    cupDiscRatio: parseFloat(rand(p.cdrRange[0], p.cdrRange[1]).toFixed(2)),
    rnflThickness: parseFloat(rand(p.rnflRange[0], p.rnflRange[1]).toFixed(1)),
    age: randInt(p.ageRange[0], p.ageRange[1]),
    cornealThickness: parseFloat(rand(p.cornealRange[0], p.cornealRange[1]).toFixed(0))
  }
}

/**
 * 根据青光眼类型生成关联性更强的症状
 */
function generateSymptoms(type) {
  const typeSymptomWeights = {
    '原发性开角型青光眼': ['视野缺损', '隧道视力', '视力模糊', '眼胀'],
    '闭角型青光眼': ['眼痛', '恶心', '头痛', '眼红', '虹视', '光晕'],
    '正常眼压性青光眼': ['视野缺损', '视力模糊', '隧道视力'],
    '青少年型青光眼': ['眼痛', '视力模糊', '光晕', '眼胀'],
    '先天性青光眼': ['畏光', '流泪', '眼红'],
    '继发性青光眼': ['眼痛', '视力模糊', '眼红', '头痛'],
    '色素性青光眼': ['光晕', '视力模糊', '眼胀'],
    '剥脱性青光眼': ['视力模糊', '光晕', '眼胀', '视野缺损']
  }
  const weighted = typeSymptomWeights[type] || SYMPTOMS.slice(0, 3)
  const base = pick(weighted, randInt(1, Math.min(3, weighted.length)))
  const extra = pick(SYMPTOMS.filter(s => !base.includes(s)), randInt(0, 2))
  return [...new Set([...base, ...extra])]
}

export function generatePatients(count = 200) {
  const patients = []
  for (let i = 1; i <= count; i++) {
    const type = GLAUCOMA_TYPES[randInt(0, GLAUCOMA_TYPES.length - 1)]
    const params = generateClinicalParams(type)
    const gender = Math.random() > 0.5 ? '男' : '女'
    const familyHistory = Math.random() > 0.65 ? 1 : 0

    patients.push({
      id: i,
      name: `患者${String(i).padStart(3, '0')}`,
      age: params.age,
      gender,
      glaucomaType: type,
      iop: params.iop,
      cupDiscRatio: params.cupDiscRatio,
      rnflThickness: params.rnflThickness,
      cornealThickness: params.cornealThickness,
      familyHistory,
      symptoms: generateSymptoms(type),
      medications: pick(MEDICATIONS, randInt(1, 3)),
      complications: Math.random() > 0.4 ? pick(COMPLICATIONS, randInt(1, 2)) : []
    })
  }
  return patients
}

export { GLAUCOMA_TYPES, SYMPTOMS, MEDICATIONS, COMPLICATIONS }
