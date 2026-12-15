Shader "Hidden/EndlessEditor/PointCloudGPU"
{
    Properties
    {
        _PointSize ("Point Size", Float) = 4.0
        _AdaptiveSize ("Adaptive Size", Float) = 1.0
        _ScreenHeight ("Screen Height", Float) = 1080.0
        _CircularPoints ("Circular Points", Float) = 1.0
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Transparent"
            "Queue" = "Transparent+100"
            "IgnoreProjector" = "True"
        }

        Pass
        {
            Name "PointCloudGPU"
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest Always
            Cull Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma target 3.5

            #include "UnityCG.cginc"

            float _PointSize;
            float _AdaptiveSize;
            float _ScreenHeight;
            float _CircularPoints;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float4 color : COLOR;
                float2 uv : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            UNITY_INSTANCING_BUFFER_START(Props)
                UNITY_DEFINE_INSTANCED_PROP(float4, _Color)
                UNITY_DEFINE_INSTANCED_PROP(float4, _WorldPos)
            UNITY_INSTANCING_BUFFER_END(Props)

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);

                // Get instance data
                float4 instanceColor = UNITY_ACCESS_INSTANCED_PROP(Props, _Color);
                float3 worldPos = UNITY_ACCESS_INSTANCED_PROP(Props, _WorldPos).xyz;

                // Calculate distance to camera
                float distToCamera = length(worldPos - _WorldSpaceCameraPos);

                // Adaptive size calculation
                float baseSize = _PointSize;
                if (_AdaptiveSize > 0.5)
                {
                    baseSize *= lerp(2.0, 0.5, saturate(distToCamera / 50.0));
                    baseSize = clamp(baseSize, 1.0, 10.0);
                }

                // Convert pixel size to world size
                float worldSize = (baseSize * distToCamera) / _ScreenHeight;
                worldSize = max(worldSize, 0.01); // Minimum size to prevent disappearing at close range

                // Billboard transformation - vector from camera TO point
                float3 cameraForward = normalize(_WorldSpaceCameraPos - worldPos);
                float3 worldUp = float3(0, 1, 0);
                float3 cameraRight = normalize(cross(worldUp, cameraForward));
                float3 cameraUp = cross(cameraForward, cameraRight);

                // Transform quad vertex to billboard orientation
                float3 billboardedPos = worldPos
                    + cameraRight * v.vertex.x * worldSize
                    + cameraUp * v.vertex.y * worldSize;

                o.vertex = UnityWorldToClipPos(billboardedPos);
                o.color = instanceColor;
                o.uv = v.uv;

                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);

                // Optional circular shape
                if (_CircularPoints > 0.5)
                {
                    float2 uv = i.uv * 2.0 - 1.0; // Remap to -1..1
                    float dist = length(uv);
                    if (dist > 1.0) discard;

                    // Soft edge for smoother appearance
                    float alpha = i.color.a * smoothstep(1.0, 0.8, dist);
                    return float4(i.color.rgb, alpha);
                }

                return i.color;
            }
            ENDCG
        }
    }

    FallBack Off
}
