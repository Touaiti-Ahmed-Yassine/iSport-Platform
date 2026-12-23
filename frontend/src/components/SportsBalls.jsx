
import { useEffect, useRef, useState } from 'react'
import * as THREE from 'three'

const NAVY = '#102C40'
const WHITE = '#F7FAFC'
const LIME = '#D8FF00'

const NAMES = ['Football', 'Basketball', 'Tennis', 'Volleyball']

function createCanvasTexture(draw) {
  const canvas = document.createElement('canvas')
  canvas.width = 1024
  canvas.height = 512

  draw(canvas.getContext('2d'))

  const texture = new THREE.CanvasTexture(canvas)
  texture.colorSpace = THREE.SRGBColorSpace
  texture.anisotropy = 4

  return texture
}

function createPaintedTexture(colorAt) {
  return createCanvasTexture((ctx) => {
    const image = ctx.createImageData(1024, 512)

    for (let y = 0; y < 512; y++) {
      const theta = ((y + 0.5) / 512) * Math.PI

      for (let x = 0; x < 1024; x++) {
        const phi = ((x + 0.5) / 1024) * Math.PI * 2

        const vector = new THREE.Vector3(
          -Math.cos(phi) * Math.sin(theta),
          Math.cos(theta),
          Math.sin(phi) * Math.sin(theta)
        )

        const hex = parseInt(colorAt(vector).slice(1), 16)
        const index = (y * 1024 + x) * 4

        image.data[index] = hex >> 16
        image.data[index + 1] = (hex >> 8) & 255
        image.data[index + 2] = hex & 255
        image.data[index + 3] = 255
      }
    }

    ctx.putImageData(image, 0, 0)
  })
}

function footballTexture() {
  const p = (1 + Math.sqrt(5)) / 2

  const centers = [
    [0, 1, p], [0, -1, p],
    [0, 1, -p], [0, -1, -p],
    [1, p, 0], [-1, p, 0],
    [1, -p, 0], [-1, -p, 0],
    [p, 0, 1], [-p, 0, 1],
    [p, 0, -1], [-p, 0, -1],
  ].map((point) => new THREE.Vector3(...point).normalize())

  const frames = centers.map((normal) => {
    const a = new THREE.Vector3(0, 1, 0).cross(normal)

    if (a.lengthSq() < 0.01) {
      a.set(1, 0, 0)
    }

    a.normalize()

    return [a, normal.clone().cross(a)]
  })

  return createPaintedTexture((v) => {
    let best = 0
    let d1 = -2
    let d2 = -2

    centers.forEach((center, index) => {
      const dot = v.dot(center)

      if (dot > d1) {
        d2 = d1
        d1 = dot
        best = index
      } else if (dot > d2) {
        d2 = dot
      }
    })

    const [a, b] = frames[best]
    const step = (Math.PI * 2) / 5
    const angle = (Math.atan2(v.dot(b), v.dot(a)) + Math.PI * 2) % step
    const edge = (0.34 * Math.cos(step / 2)) /
      Math.cos(angle - step / 2)

    if (Math.acos(Math.min(1, d1)) < edge) {
      return NAVY
    }

    return d1 - d2 < 0.008 ? '#B8C2CC' : WHITE
  })
}

function basketballTexture() {
  return createPaintedTexture((v) => {
    const seam =
      Math.abs(v.y) < 0.018 ||
      Math.abs(v.x) < 0.018 ||
      Math.abs(Math.abs(v.z) - (0.55 + 0.35 * v.y * v.y)) < 0.018

    return seam ? '#1A1208' : '#D96A25'
  })
}

function createCurvedTexture(base, lines) {
  return createCanvasTexture((ctx) => {
    ctx.fillStyle = base
    ctx.fillRect(0, 0, 1024, 512)

    lines.forEach(([color, width, curve]) => {
      ctx.strokeStyle = color
      ctx.lineWidth = width
      ctx.beginPath()

      for (let x = 0; x <= 1024; x += 8) {
        ctx.lineTo(
          x,
          curve((x / 1024) * Math.PI * 2)
        )
      }

      ctx.stroke()
    })
  })
}

const TEXTURES = {
  Football: footballTexture,
  Basketball: basketballTexture,
  Tennis: () =>
    createCurvedTexture(LIME, [
      [WHITE, 18, (a) => 256 + 130 * Math.sin(a * 2)],
    ]),
  Volleyball: () =>
    createCurvedTexture(WHITE, [
      [NAVY, 40, (a) => 120 + 45 * Math.sin(a * 3)],
      [LIME, 40, (a) => 256 + 45 * Math.sin(a * 3 + 2)],
      [NAVY, 40, (a) => 392 + 45 * Math.sin(a * 3 + 4)],
    ]),
}

export default function SportsBalls({ height = 440 }) {
  const host = useRef(null)
  const current = useRef('Football')

  const [active, setActive] = useState('Football')
  const [error, setError] = useState(false)

  current.current = active

  useEffect(() => {
    const el = host.current

    if (!el) return

    let renderer
    let observer
    let animationFrameActive = true

    const balls = []
    const geometry = new THREE.SphereGeometry(1, 64, 64)

    try {
      renderer = new THREE.WebGLRenderer({
        antialias: true,
        alpha: true,
        powerPreference: 'high-performance',
      })

      renderer.setPixelRatio(
        Math.min(window.devicePixelRatio || 1, 1.5)
      )

      renderer.outputColorSpace = THREE.SRGBColorSpace
      el.appendChild(renderer.domElement)

      const scene = new THREE.Scene()

      const camera = new THREE.PerspectiveCamera(38, 1, 0.1, 100)
      camera.position.set(0, 0.6, 10)
      camera.lookAt(0, 0, 0)

      scene.add(
        new THREE.HemisphereLight(WHITE, NAVY, 1.5)
      )

      const keyLight = new THREE.DirectionalLight('#FFFFFF', 2)
      keyLight.position.set(3, 5, 6)
      scene.add(keyLight)

      const rimLight = new THREE.PointLight(LIME, 25)
      rimLight.position.set(-4, 1, -1)
      scene.add(rimLight)

      NAMES.forEach((name) => {
        const material = new THREE.MeshStandardMaterial({
          map: TEXTURES[name](),
          roughness: name === 'Tennis' ? 0.95 : 0.5,
        })

        const ball = new THREE.Mesh(geometry, material)
        ball.name = name
        scene.add(ball)
        balls.push(ball)
      })

      const mouse = { x: 0, y: 0 }
      const target = new THREE.Vector3()
      const raycaster = new THREE.Raycaster()
      const pointer = new THREE.Vector2()

      const onPointerMove = (event) => {
        const rect = el.getBoundingClientRect()

        mouse.x = (
          (event.clientX - rect.left) / rect.width
        ) - 0.5

        mouse.y = (
          (event.clientY - rect.top) / rect.height
        ) - 0.5
      }

      const onPointerLeave = () => {
        mouse.x = 0
        mouse.y = 0
      }

      const onClick = (event) => {
        const rect = renderer.domElement.getBoundingClientRect()

        pointer.x = (
          ((event.clientX - rect.left) / rect.width) * 2
        ) - 1

        pointer.y = -(
          ((event.clientY - rect.top) / rect.height) * 2
        ) + 1

        raycaster.setFromCamera(pointer, camera)

        const hits = raycaster.intersectObjects(balls)

        if (hits.length > 0) {
          setActive(hits[0].object.name)
        }
      }

      el.addEventListener('pointermove', onPointerMove)
      el.addEventListener('pointerleave', onPointerLeave)
      renderer.domElement.addEventListener('click', onClick)

      const resize = () => {
        const width = el.clientWidth
        const currentHeight = el.clientHeight

        if (!width || !currentHeight) return

        renderer.setSize(width, currentHeight, false)

        camera.aspect = width / currentHeight
        camera.position.z = width < 480 ? 12 : 10
        camera.updateProjectionMatrix()
      }

      observer = new ResizeObserver(resize)
      observer.observe(el)
      resize()

      const reducedMotion = window.matchMedia(
        '(prefers-reduced-motion: reduce)'
      )

      let time = 0

      const slots = [
        [-2.7, 1.4, -2],
        [2.8, 1.5, -1.5],
        [2.3, -1.3, 0],
      ]

      const animate = () => {
        if (!animationFrameActive) return

        if (!reducedMotion.matches) {
          time += 0.012
        }

        let slot = 0

        balls.forEach((ball, index) => {
          const isActive = ball.name === current.current

          const [x, y, z] = isActive
            ? [0, 0, 1.2]
            : slots[slot++]

          ball.position.lerp(
            target.set(
              x,
              y + Math.sin(time * 1.6 + index * 1.7) * 0.18,
              z
            ),
            0.07
          )

          const scale = isActive ? 1.75 : 0.65

          ball.scale.setScalar(
            THREE.MathUtils.lerp(ball.scale.x, scale, 0.07)
          )

          if (!reducedMotion.matches) {
            ball.rotation.y += 0.006
            ball.rotation.x = Math.sin(time + index) * 0.3
          }
        })

        if (!reducedMotion.matches) {
          scene.rotation.y += (
            mouse.x * 0.35 - scene.rotation.y
          ) * 0.05

          scene.rotation.x += (
            mouse.y * 0.12 - scene.rotation.x
          ) * 0.05
        }

        renderer.render(scene, camera)
      }

      renderer.setAnimationLoop(animate)

      return () => {
        animationFrameActive = false

        renderer.setAnimationLoop(null)

        observer?.disconnect()

        el.removeEventListener('pointermove', onPointerMove)
        el.removeEventListener('pointerleave', onPointerLeave)

        renderer.domElement.removeEventListener('click', onClick)

        balls.forEach((ball) => {
          ball.material.map?.dispose()
          ball.material.dispose()
          scene.remove(ball)
        })

        geometry.dispose()
        renderer.dispose()

        el.replaceChildren()
      }
    } catch (err) {
      console.error('SportsBalls WebGL initialization failed:', err)

      animationFrameActive = false
      observer?.disconnect()

      balls.forEach((ball) => {
        ball.material.map?.dispose()
        ball.material.dispose()
      })

      geometry.dispose()
      renderer?.dispose()

      el.replaceChildren()
      setError(true)
    }
  }, [])

  if (error) {
    return (
      <div className="sports-balls-fallback">
        <span>iSPORT</span>
        <p>Discover your next sport.</p>
      </div>
    )
  }

  return (
    <div className="sports-balls-container">
      <div
        ref={host}
        className="sports-balls-canvas"
        style={{ height }}
        aria-label="Interactive 3D sports balls"
      />

      <div
        className="sports-balls-controls"
        aria-label="Choose a sport"
      >
        {NAMES.map((name) => (
          <button
            key={name}
            type="button"
            onClick={() => setActive(name)}
            aria-pressed={active === name}
            className={
              active === name
                ? 'sports-ball-button active'
                : 'sports-ball-button'
            }
          >
            {name}
          </button>
        ))}
      </div>
    </div>
  )
}
