package com.satria.indostrike

import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.opengl.Matrix
import com.google.ar.core.Frame
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer

/// Merender frame kamera belakang ARCore sebagai background dunia nyata.
/// transformDisplayUvCoords menulis UV yang sudah disesuaikan rotasi layar
/// langsung ke buffer atribut; u_TextureTransform sengaja identitas.
class BackgroundRenderer {
    var textureId: Int = -1
        private set

    private var program = 0
    private var positionHandle = 0
    private var texCoordHandle = 0
    private var textureHandle = 0
    private var textureTransformHandle = 0
    private lateinit var quadCoords: FloatBuffer
    private lateinit var quadTexCoords: FloatBuffer
    private lateinit var transformedTexCoords: FloatBuffer
    private val identityUv = FloatArray(16)

    fun createOnGlThread() {
        textureId = GlUtil.newTexture()
        program = GlUtil.program(VERTEX_SHADER, FRAGMENT_SHADER)
        positionHandle = GLES20.glGetAttribLocation(program, "a_Position")
        texCoordHandle = GLES20.glGetAttribLocation(program, "a_TexCoord")
        textureHandle = GLES20.glGetUniformLocation(program, "u_Texture")
        textureTransformHandle = GLES20.glGetUniformLocation(program, "u_TextureTransform")
        quadCoords = directFloatBuffer(QUAD_COORDS)
        quadTexCoords = directFloatBuffer(QUAD_TEXCOORDS)
        transformedTexCoords = directFloatBuffer(QUAD_TEXCOORDS)
        Matrix.setIdentityM(identityUv, 0)
    }

    fun draw(frame: Frame) {
        if (frame.hasDisplayGeometryChanged()) {
            quadTexCoords.position(0)
            transformedTexCoords.position(0)
            frame.transformDisplayUvCoords(quadTexCoords, transformedTexCoords)
        }
        GLES20.glDisable(GLES20.GL_DEPTH_TEST)
        GLES20.glDepthMask(false)
        GLES20.glUseProgram(program)
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, textureId)
        GLES20.glUniform1i(textureHandle, 0)
        GLES20.glUniformMatrix4fv(textureTransformHandle, 1, false, identityUv, 0)

        quadCoords.position(0)
        GLES20.glVertexAttribPointer(positionHandle, 2, GLES20.GL_FLOAT, false, 0, quadCoords)
        GLES20.glEnableVertexAttribArray(positionHandle)
        transformedTexCoords.position(0)
        GLES20.glVertexAttribPointer(texCoordHandle, 2, GLES20.GL_FLOAT, false, 0, transformedTexCoords)
        GLES20.glEnableVertexAttribArray(texCoordHandle)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
        GLES20.glDisableVertexAttribArray(positionHandle)
        GLES20.glDisableVertexAttribArray(texCoordHandle)
        GLES20.glDepthMask(true)
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
    }

    private companion object {
        val QUAD_COORDS = floatArrayOf(-1f, -1f, -1f, 1f, 1f, -1f, 1f, 1f)
        val QUAD_TEXCOORDS = floatArrayOf(0f, 0f, 0f, 1f, 1f, 0f, 1f, 1f)

        fun directFloatBuffer(values: FloatArray): FloatBuffer {
            val bytes = ByteBuffer.allocateDirect(values.size * Float.SIZE_BYTES)
                .order(ByteOrder.nativeOrder())
            val buffer = bytes.asFloatBuffer()
            buffer.put(values)
            buffer.position(0)
            return buffer
        }

        const val VERTEX_SHADER = """
            attribute vec4 a_Position;
            attribute vec2 a_TexCoord;
            uniform mat4 u_TextureTransform;
            varying vec2 v_TexCoord;
            void main() {
                gl_Position = a_Position;
                v_TexCoord = (u_TextureTransform * vec4(a_TexCoord.x, a_TexCoord.y, 0.0, 1.0)).xy;
            }
        """

        const val FRAGMENT_SHADER = """
            #extension GL_OES_EGL_image_external : require
            precision mediump float;
            uniform samplerExternalOES u_Texture;
            varying vec2 v_TexCoord;
            void main() {
                gl_FragColor = texture2D(u_Texture, v_TexCoord);
            }
        """
    }
}
