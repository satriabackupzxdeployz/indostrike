package com.satria.indostrike

import android.opengl.GLES20
import kotlin.math.cos
import kotlin.math.sin

/** Geometri low-poly kartun yang dibuat runtime. Tidak butuh file 3D di APK untuk object dasar. */
data class MeshData(
    val positions: FloatArray,
    val normals: FloatArray,
    val indices: ShortArray,
)

class GpuMesh(private val data: MeshData) {
    private var vertexBuffer = 0
    private var normalBuffer = 0
    private var indexBuffer = 0
    private var uploaded = false
    val indexCount: Int get() = data.indices.size

    fun upload() {
        if (uploaded) return
        val buffers = IntArray(3)
        GLES20.glGenBuffers(3, buffers, 0)
        vertexBuffer = buffers[0]
        normalBuffer = buffers[1]
        indexBuffer = buffers[2]

        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, vertexBuffer)
        GLES20.glBufferData(
            GLES20.GL_ARRAY_BUFFER,
            data.positions.size * 4,
            GlUtil.floatBuffer(data.positions),
            GLES20.GL_STATIC_DRAW,
        )
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, normalBuffer)
        GLES20.glBufferData(
            GLES20.GL_ARRAY_BUFFER,
            data.normals.size * 4,
            GlUtil.floatBuffer(data.normals),
            GLES20.GL_STATIC_DRAW,
        )
        GLES20.glBindBuffer(GLES20.GL_ELEMENT_ARRAY_BUFFER, indexBuffer)
        GLES20.glBufferData(
            GLES20.GL_ELEMENT_ARRAY_BUFFER,
            data.indices.size * 2,
            GlUtil.shortBuffer(data.indices),
            GLES20.GL_STATIC_DRAW,
        )
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, 0)
        GLES20.glBindBuffer(GLES20.GL_ELEMENT_ARRAY_BUFFER, 0)
        uploaded = true
    }

    fun bind(positionHandle: Int, normalHandle: Int) {
        upload()
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, vertexBuffer)
        GLES20.glVertexAttribPointer(positionHandle, 3, GLES20.GL_FLOAT, false, 0, 0)
        GLES20.glEnableVertexAttribArray(positionHandle)
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, normalBuffer)
        GLES20.glVertexAttribPointer(normalHandle, 3, GLES20.GL_FLOAT, false, 0, 0)
        GLES20.glEnableVertexAttribArray(normalHandle)
        GLES20.glBindBuffer(GLES20.GL_ELEMENT_ARRAY_BUFFER, indexBuffer)
    }

    fun release() {
        if (!uploaded) return
        GLES20.glDeleteBuffers(3, intArrayOf(vertexBuffer, normalBuffer, indexBuffer), 0)
        uploaded = false
    }
}

object MeshFactory {
    fun box(width: Float, height: Float, depth: Float): MeshData {
        val x = width / 2f
        val y = height / 2f
        val z = depth / 2f
        val p = floatArrayOf(
            -x, -y, z, x, -y, z, x, y, z, -x, y, z,
            -x, -y, -z, -x, y, -z, x, y, -z, x, -y, -z,
            -x, y, z, x, y, z, x, y, -z, -x, y, -z,
            -x, -y, z, -x, -y, -z, x, -y, -z, x, -y, z,
            x, -y, z, x, -y, -z, x, y, -z, x, y, z,
            -x, -y, z, -x, y, z, -x, y, -z, -x, -y, -z,
        )
        val n = floatArrayOf(
            0f, 0f, 1f, 0f, 0f, 1f, 0f, 0f, 1f, 0f, 0f, 1f,
            0f, 0f, -1f, 0f, 0f, -1f, 0f, 0f, -1f, 0f, 0f, -1f,
            0f, 1f, 0f, 0f, 1f, 0f, 0f, 1f, 0f, 0f, 1f, 0f,
            0f, -1f, 0f, 0f, -1f, 0f, 0f, -1f, 0f, 0f, -1f, 0f,
            1f, 0f, 0f, 1f, 0f, 0f, 1f, 0f, 0f, 1f, 0f, 0f,
            -1f, 0f, 0f, -1f, 0f, 0f, -1f, 0f, 0f, -1f, 0f, 0f,
        )
        val idx = ShortArray(36)
        for (face in 0 until 6) {
            val base = face * 4
            val offset = face * 6
            idx[offset] = base.toShort()
            idx[offset + 1] = (base + 1).toShort()
            idx[offset + 2] = (base + 2).toShort()
            idx[offset + 3] = base.toShort()
            idx[offset + 4] = (base + 2).toShort()
            idx[offset + 5] = (base + 3).toShort()
        }
        return MeshData(p, n, idx)
    }

    fun cylinder(radius: Float, height: Float, segments: Int = 12, topRadius: Float = radius): MeshData {
        val p = ArrayList<Float>()
        val n = ArrayList<Float>()
        val idx = ArrayList<Short>()
        val half = height / 2f
        for (i in 0 until segments) {
            val a0 = (i * 2f * Math.PI / segments).toFloat()
            val a1 = ((i + 1) * 2f * Math.PI / segments).toFloat()
            val c0 = cos(a0); val s0 = sin(a0)
            val c1 = cos(a1); val s1 = sin(a1)
            val base = p.size / 3
            p.addAll(listOf(c0 * radius, -half, s0 * radius, c1 * radius, -half, s1 * radius, c1 * topRadius, half, s1 * topRadius, c0 * topRadius, half, s0 * topRadius))
            n.addAll(listOf(c0, 0f, s0, c1, 0f, s1, c1, 0f, s1, c0, 0f, s0))
            idx.addAll(listOf(base.toShort(), (base + 1).toShort(), (base + 2).toShort(), base.toShort(), (base + 2).toShort(), (base + 3).toShort()))
        }
        val topCenter = p.size / 3
        p.addAll(listOf(0f, half, 0f)); n.addAll(listOf(0f, 1f, 0f))
        for (i in 0 until segments) {
            val a0 = (i * 2f * Math.PI / segments).toFloat()
            val a1 = ((i + 1) * 2f * Math.PI / segments).toFloat()
            val base = p.size / 3
            p.addAll(listOf(cos(a0) * topRadius, half, sin(a0) * topRadius, cos(a1) * topRadius, half, sin(a1) * topRadius))
            n.addAll(listOf(0f, 1f, 0f, 0f, 1f, 0f))
            idx.addAll(listOf(topCenter.toShort(), base.toShort(), (base + 1).toShort()))
        }
        val bottomCenter = p.size / 3
        p.addAll(listOf(0f, -half, 0f)); n.addAll(listOf(0f, -1f, 0f))
        for (i in 0 until segments) {
            val a0 = (i * 2f * Math.PI / segments).toFloat()
            val a1 = ((i + 1) * 2f * Math.PI / segments).toFloat()
            val base = p.size / 3
            p.addAll(listOf(cos(a1) * radius, -half, sin(a1) * radius, cos(a0) * radius, -half, sin(a0) * radius))
            n.addAll(listOf(0f, -1f, 0f, 0f, -1f, 0f))
            idx.addAll(listOf(bottomCenter.toShort(), base.toShort(), (base + 1).toShort()))
        }
        return MeshData(p.toFloatArray(), n.toFloatArray(), idx.toShortArray())
    }

    fun sphere(radius: Float, rings: Int = 7, segments: Int = 10): MeshData {
        val p = ArrayList<Float>()
        val n = ArrayList<Float>()
        val idx = ArrayList<Short>()
        for (r in 0..rings) {
            val phi = (r * Math.PI / rings).toFloat()
            for (s in 0..segments) {
                val theta = (s * 2f * Math.PI / segments).toFloat()
                val nx = sin(phi) * cos(theta)
                val ny = cos(phi)
                val nz = sin(phi) * sin(theta)
                p.addAll(listOf(nx * radius, ny * radius, nz * radius))
                n.addAll(listOf(nx, ny, nz))
            }
        }
        val stride = segments + 1
        for (r in 0 until rings) {
            for (s in 0 until segments) {
                val a = (r * stride + s).toShort()
                val b = ((r + 1) * stride + s).toShort()
                idx.addAll(listOf(a, b, (a + 1).toShort(), (a + 1).toShort(), b, (b + 1).toShort()))
            }
        }
        return MeshData(p.toFloatArray(), n.toFloatArray(), idx.toShortArray())
    }

    fun ring(inner: Float = 0.94f, outer: Float = 1f, segments: Int = 64): MeshData {
        val p = ArrayList<Float>()
        val n = ArrayList<Float>()
        val idx = ArrayList<Short>()
        for (i in 0..segments) {
            val a = (i * 2f * Math.PI / segments).toFloat()
            p.addAll(listOf(cos(a) * inner, 0f, sin(a) * inner, cos(a) * outer, 0f, sin(a) * outer))
            n.addAll(listOf(0f, 1f, 0f, 0f, 1f, 0f))
        }
        for (i in 0 until segments) {
            val base = (i * 2).toShort()
            idx.addAll(listOf(base, (base + 1).toShort(), (base + 2).toShort(), (base + 1).toShort(), (base + 3).toShort(), (base + 2).toShort()))
        }
        return MeshData(p.toFloatArray(), n.toFloatArray(), idx.toShortArray())
    }

    /** Tangan low-poly: telapak + empat jari + ibu jari. Semua bagian jadi satu mesh. */
    fun hand(): MeshData {
        val p = ArrayList<Float>()
        val n = ArrayList<Float>()
        val idx = ArrayList<Short>()

        fun add(box: MeshData, dx: Float, dy: Float, dz: Float) {
            val base = p.size / 3
            for (i in box.positions.indices step 3) {
                p.add(box.positions[i] + dx)
                p.add(box.positions[i + 1] + dy)
                p.add(box.positions[i + 2] + dz)
            }
            n.addAll(box.normals.asList())
            for (value in box.indices) {
                idx.add((base + value).toShort())
            }
        }

        add(box(0.62f, 0.18f, 0.72f), 0f, 0f, 0f)
        val finger = box(0.12f, 0.13f, 0.34f)
        add(finger, -0.21f, 0.02f, -0.48f)
        add(finger, -0.07f, 0.02f, -0.50f)
        add(finger, 0.07f, 0.02f, -0.50f)
        add(finger, 0.21f, 0.02f, -0.46f)
        add(box(0.16f, 0.14f, 0.3f), 0.36f, 0.02f, -0.06f)
        return MeshData(p.toFloatArray(), n.toFloatArray(), idx.toShortArray())
    }

}

class MeshRenderer {
    private var program = 0
    private var positionHandle = 0
    private var normalHandle = 0
    private var mvpHandle = 0
    private var colorHandle = 0

    fun createOnGlThread() {
        program = GlUtil.program(VERTEX_SHADER, FRAGMENT_SHADER)
        positionHandle = GLES20.glGetAttribLocation(program, "a_Position")
        normalHandle = GLES20.glGetAttribLocation(program, "a_Normal")
        mvpHandle = GLES20.glGetUniformLocation(program, "u_MVP")
        colorHandle = GLES20.glGetUniformLocation(program, "u_Color")
    }

    fun begin() {
        GLES20.glUseProgram(program)
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
        GLES20.glDepthFunc(GLES20.GL_LEQUAL)
        GLES20.glEnable(GLES20.GL_BLEND)
        GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA, GLES20.GL_ONE_MINUS_SRC_ALPHA)
    }

    fun draw(mesh: GpuMesh, mvp: FloatArray, color: FloatArray) {
        mesh.bind(positionHandle, normalHandle)
        GLES20.glUniformMatrix4fv(mvpHandle, 1, false, mvp, 0)
        GLES20.glUniform4fv(colorHandle, 1, color, 0)
        GLES20.glDrawElements(GLES20.GL_TRIANGLES, mesh.indexCount, GLES20.GL_UNSIGNED_SHORT, 0)
    }

    fun end() {
        GLES20.glDisableVertexAttribArray(positionHandle)
        GLES20.glDisableVertexAttribArray(normalHandle)
        GLES20.glDisable(GLES20.GL_BLEND)
        GLES20.glDisable(GLES20.GL_DEPTH_TEST)
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, 0)
        GLES20.glBindBuffer(GLES20.GL_ELEMENT_ARRAY_BUFFER, 0)
    }

    private companion object {
        const val VERTEX_SHADER = """
            attribute vec4 a_Position;
            attribute vec3 a_Normal;
            uniform mat4 u_MVP;
            varying vec3 v_Normal;
            void main() {
                v_Normal = a_Normal;
                gl_Position = u_MVP * a_Position;
            }
        """
        const val FRAGMENT_SHADER = """
            precision mediump float;
            uniform vec4 u_Color;
            varying vec3 v_Normal;
            void main() {
                float diffuse = 0.62 + 0.38 * max(dot(normalize(v_Normal), normalize(vec3(0.35, 1.0, 0.25))), 0.0);
                gl_FragColor = vec4(u_Color.rgb * diffuse, u_Color.a);
            }
        """
    }
}
