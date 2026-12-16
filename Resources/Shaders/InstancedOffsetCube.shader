Shader "Hidden/EndlessEditor/InstancedOffsetCube"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _AboveColor ("Above Terrain Color", Color) = (1, 0.2, 0.2, 0.85)
        _BelowColor ("Below Terrain Color", Color) = (1, 1, 1, 0.15)
        _HeightMap ("Terrain Height Map", 2D) = "black" {}
        _HeightMapMin ("Height Map World Min (XYZ)", Vector) = (0,0,0,0)
        _HeightMapMax ("Height Map World Max (XYZ)", Vector) = (1,1,1,0)
        [Toggle] _DepthCompare ("Depth Compare Mode", Float) = 0
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Transparent"
            "Queue" = "Transparent+100"
            "IgnoreProjector" = "True"
        }

        // ---- Depth-compare pre-pass: draw fragments occluded by terrain ----
        // This pass uses ZTest Greater to ONLY render pixels that are behind
        // scene geometry (terrain). They appear as a faint ghost showing where
        // offsets exist beneath the surface.
        Pass
        {
            Name "BehindTerrain"
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest Greater
            Cull Back

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma multi_compile _ _DEPTHCOMPARE_ON
            #pragma multi_compile _ _HIDEBELOWTERRAIN_ON
            #pragma target 3.5

            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            float4 _BelowColor;

            UNITY_INSTANCING_BUFFER_START(Props)
                UNITY_DEFINE_INSTANCED_PROP(float4, _Color)
            UNITY_INSTANCING_BUFFER_END(Props)

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);

                #ifdef _HIDEBELOWTERRAIN_ON
                    discard;
                    return fixed4(0,0,0,0);
                #endif

                #ifdef _DEPTHCOMPARE_ON
                    return _BelowColor;
                #else
                    // When depth compare is off, this pass does nothing
                    discard;
                    return fixed4(0,0,0,0);
                #endif
            }
            ENDCG
        }

        // ---- Normal passes: draw fragments visible in front of terrain ----

        // Pass 1: Back faces first (ensures front faces draw on top)
        Pass
        {
            Name "BackFaces"
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite On
            ZTest LEqual
            Cull Front

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma multi_compile _ _DEPTHCOMPARE_ON
            #pragma multi_compile _ _HIDEBELOWTERRAIN_ON
            #pragma target 3.5

            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            sampler2D _HeightMap;
            float4 _HeightMapMin;
            float4 _HeightMapMax;
            float4 _AboveColor;
            float4 _BelowColor;

            UNITY_INSTANCING_BUFFER_START(Props)
                UNITY_DEFINE_INSTANCED_PROP(float4, _Color)
            UNITY_INSTANCING_BUFFER_END(Props)

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);

                #ifdef _DEPTHCOMPARE_ON
                    float2 uv = float2(
                        (i.worldPos.x - _HeightMapMin.x) / (_HeightMapMax.x - _HeightMapMin.x),
                        (i.worldPos.z - _HeightMapMin.z) / (_HeightMapMax.z - _HeightMapMin.z)
                    );
                    float heightNorm = tex2D(_HeightMap, uv).r;
                    float terrainY = lerp(_HeightMapMin.y, _HeightMapMax.y, heightNorm);
                    bool isAbove = i.worldPos.y > terrainY;

                    #ifdef _HIDEBELOWTERRAIN_ON
                        if (!isAbove) discard;
                    #endif

                    return isAbove ? _AboveColor : _BelowColor;
                #else
                    return UNITY_ACCESS_INSTANCED_PROP(Props, _Color);
                #endif
            }
            ENDCG
        }

        // Pass 2: Front faces on top (overwrites back faces via depth test)
        Pass
        {
            Name "FrontFaces"
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite On
            ZTest LEqual
            Cull Back

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #pragma multi_compile _ _DEPTHCOMPARE_ON
            #pragma multi_compile _ _HIDEBELOWTERRAIN_ON
            #pragma target 3.5

            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float3 worldPos : TEXCOORD0;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            sampler2D _HeightMap;
            float4 _HeightMapMin;
            float4 _HeightMapMax;
            float4 _AboveColor;
            float4 _BelowColor;

            UNITY_INSTANCING_BUFFER_START(Props)
                UNITY_DEFINE_INSTANCED_PROP(float4, _Color)
            UNITY_INSTANCING_BUFFER_END(Props)

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.worldPos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);

                #ifdef _DEPTHCOMPARE_ON
                    float2 uv = float2(
                        (i.worldPos.x - _HeightMapMin.x) / (_HeightMapMax.x - _HeightMapMin.x),
                        (i.worldPos.z - _HeightMapMin.z) / (_HeightMapMax.z - _HeightMapMin.z)
                    );
                    float heightNorm = tex2D(_HeightMap, uv).r;
                    float terrainY = lerp(_HeightMapMin.y, _HeightMapMax.y, heightNorm);
                    bool isAbove = i.worldPos.y > terrainY;

                    #ifdef _HIDEBELOWTERRAIN_ON
                        if (!isAbove) discard;
                    #endif

                    return isAbove ? _AboveColor : _BelowColor;
                #else
                    return UNITY_ACCESS_INSTANCED_PROP(Props, _Color);
                #endif
            }
            ENDCG
        }
    }

    // Fallback for older hardware
    FallBack "Unlit/Transparent"
}
